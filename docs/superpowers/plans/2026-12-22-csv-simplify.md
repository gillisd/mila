# Simplify the CSV part: one rule for writing, one for reading

## Context

`lib/mila/csv` grew through review rounds: each finding added a guard, and the guards now outweigh the idea. The
private machinery is 682 lines in nine files (`Input`, `Callback`, `Heading`, `Layout`, `RowSequence`, `Item`,
`ValueLine`, `CollectionMethods`, `RecordMethods`). This plan cuts it to 294 lines in four (`Input`, `Item`, `Layout`,
`RowSequence`) by replacing the special cases with two rules:

- **Writing.** The first item decides the shape of the whole collection: records are written by the names of their
  fields, rows (arrays) as they are, values as one line. Every later item has to be the same shape. A field a record
  lacks is blank; a field with no column raises. `headers: [...]` picks columns by name, as Ruby's `CSV` does when it
  writes a hash.
- **Reading.** Ruby's `CSV` reads. A field a row lacks is nil, as `CSV` reads it; a field with no name to go by (a row
  wider than the header, or a repeated header name) raises.

The public methods stay: `to_csv`, `to_tsv`, `write_csv(io)`, `to_csv_table`, `to_csv_document`, `each_csv_record`,
`each_tsv_record`, `Mila::CSV::Document`, `Mila::CSV::Error`.

## Behaviour that changes

Writing:

1. `headers: [...]` picks columns by name, so it can reorder and take a subset. It no longer renames by position:
   `orders.to_csv(headers: [:order, :amount])` gave `order,amount`; it now gives two blank columns. To rename, map
   the records or write rows: `orders.map(&:values).to_csv(headers: ["Order", "Amount"])`.
2. An array is a row, written as it is. `[[1, 20], [2, 35]].to_csv` is `"1,20\n2,35\n"` instead of raising "was taken
   as headers". Given headers are written above rows, with no width check.
3. Mixed shapes raise: a row after a record was written by position, and a record after a header row by name.
4. Values under given headers are written (`[1, 2].to_csv(headers: [:a, :b])`), and `[1, 2].to_csv_table` is a table
   with those headers and no rows; both raised before.
5. A record is a Hash, Struct, Data or `CSV::Row`. An object that only has `keys` and `values` is a value; call `to_h`.
6. Field names of any type are written (`{ 1 => "a" }.to_csv`); non-text names raised before.
7. Given headers are checked only for being an Array; empty, repeated or non-text names raised `ArgumentError` before.
8. A `CSV::Table` is written as its rows with no special cases: an empty table writes nothing, and a table read with
   `return_headers` or switched to column mode is written as `each` yields it.
9. `Document#column_names` returns given headers as given, not as symbols.
10. `to_csv_table` of rows takes the first row as headers, also with `headers: false`.

Reading:

11. A row shorter than the header has nil for the rest, as `CSV` reads it; it raised before.
12. Given headers go straight to `CSV`. A repeated name still raises `Mila::CSV::Error` on the first row; the up-front
    `ArgumentError` checks are gone.
13. A `CSV::MalformedCSVError` that the caller's own block or converter raises is reported as `Mila::CSV::Error` with
    the original as its `cause`. Every other error from the caller's code still passes through unchanged, and the
    code still runs in the caller's fiber.
14. Blank lines are skipped with `headers: false` too.
15. The repeated-header message is `the header [:a, :a] repeats :a; read with headers: false to keep every field`.

Modules: `CollectionMethods` and `RecordMethods` are gone; `to_csv_document` lives in `OutputMethods`, and
`Document.for` wraps a single record itself.

## Caveats

- Reading must iterate `CSV#each` with a block. An external enumerator (`rows.next`) runs converters in another fiber,
  where fiber-local state such as `Time.zone` is lost, and takes a `StopIteration` from a converter as the end of the
  data. The tests for both stay.
- The depth guard stays (`MAX_DEPTH = 100`): a hash or array that contains itself raises `Mila::CSV::Error`.
- 49 tests go with the behaviour they pinned (1,027 → 978).

Patches verified with `git apply --check` on master 5fc5d22 and applied as the four commits before this one.
a time to a clean clone of master, `bundle exec rake` passes after each: 978 tests, 0 failures, no rubocop offenses,
RBS valid.

---

### Patch 1: `01-read-through-one-input.patch` — read through one `Input`; delete `Callback`

```diff
--- a/lib/mila/csv/input.rb
+++ b/lib/mila/csv/input.rb
@@ -2,8 +2,11 @@
 
 module Mila
   module CSV
-    # Input reads the records of a String, an IO or a Pathname through Ruby's `CSV`, with any option of `CSV.new`.
-    class Input < Data.define(:source, :options) # :nodoc:
+    # Input is the records of a String, an IO or a Pathname, read through Ruby's `CSV` with any option of `CSV.new`.
+    # A missing field is nil, as `CSV` reads it; a field with no name to go by raises.
+    class Input # :nodoc:
+      include Enumerable
+
       # Everything but words, spaces and the dots inside a nested name.
       PUNCTUATION = /[^[:word:]\s.]|(?<![[:word:]])\.|\.(?![[:word:]])/
       SYMBOL_HEADER = lambda do
@@ -16,117 +19,45 @@
       end
       private_constant :PUNCTUATION, :SYMBOL_HEADER
 
-      # Returns the input that reads `source`, by default as hashes keyed by the header line's names as symbols.
-      def self.for(source, **options)
-        options = { headers: true, **options }
-        options = { skip_blanks: true, **options } if options[:headers]
-        options = { header_converters: SYMBOL_HEADER, **options } if options[:headers] == true
-        guarded_options = Callback.guard_options(options)
-        new(source:, options: guarded_options)
-      end
-
-      def initialize(source:, options:)
-        super
-        verify_headers
+      # Reads `source`, by default as hashes keyed by the header line's names as symbols.
+      def initialize(source, **options)
+        @source = source
+        @options = { headers: true, skip_blanks: true, **options }
+        @options = { header_converters: SYMBOL_HEADER, **@options } if @options[:headers] == true
       end
 
-      # Yields each record, or returns an Enumerator of them.
-      def each(&)
-        return enum_for(:each) unless block_given?
-
+      # Yields each record. The caller's block and converters run here as they would under `CSV` itself.
+      def each
         begin
-          open_csv { read_records(it, &) }
+          open_csv do |csv|
+            csv.each { yield record_for(it, names: csv.headers) }
+          end
         rescue ::CSV::MalformedCSVError => e
           raise Error, e.message
-        rescue Callback::Failure => e
-          raise e.cause, cause: e.cause.cause
         end
         self
       end
 
       private
 
-      # Raises ArgumentError unless the given `headers` are text, at least one, none blank, each named once.
-      def verify_headers
-        return if options[:headers] in true | false
-        return if named_once?(split_headers)
-
-        raise ArgumentError, "headers must name each column once, not #{options[:headers].inspect}"
-      end
-
-      # Returns whether `names` are text, at least one, none blank, and none repeated.
-      def named_once?(names)
-        texts = names.map { it.to_s.strip if it in String | Symbol }
-        texts.any? && texts.none? { it.nil? || it.empty? } && texts.uniq.size == texts.size
-      end
-
-      # Returns the given headers as names, splitting a String as one CSV line.
-      def split_headers
-        case options[:headers]
-        in ::Array => names then names
-        in ::String => line then parse_names(line)
-        in other
-          raise ArgumentError, "headers must be true, false, a String or an Array of Strings or Symbols, " \
-                               "not #{other.inspect}"
-        end
-      end
-
-      def parse_names(line)
-        dialect = options.slice(:col_sep, :quote_char)
-        begin
-          names, *others = ::CSV.parse(line, **dialect)
-        rescue ::CSV::MalformedCSVError => e
-          raise ArgumentError, "headers must be one CSV line, not #{line.inspect}: #{e.message}"
-        end
-        raise ArgumentError, "headers must be one CSV line, not #{line.inspect}" if others.any?
-
-        names.to_a
-      end
-
       # Yields a `CSV` reading the source, closing it afterwards when it opened a file.
       def open_csv(&)
-        return ::CSV.open(source, **options, &) if source.is_a?(::Pathname)
+        return ::CSV.open(@source, **@options, &) if @source.is_a?(::Pathname)
 
-        yield ::CSV.new(source, **options)
+        yield ::CSV.new(@source, **@options)
       end
 
-      # Yields each record of `csv`, guarding the block.
-      def read_records(csv)
-        csv.each do
-          record = options[:headers] ? build_record(it, csv:) : it
-          Callback.guard { yield record }
-        end
-      end
+      # Returns the row as a hash keyed by the header's `names`, or as it is when there is no header.
+      def record_for(row, names:)
+        return row unless row.is_a?(::CSV::Row)
+        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > names.size
 
-      # Returns the `row` that `csv` just read as a hash keyed by its header, raising when a field would be left out.
-      def build_record(row, csv:)
-        verify_width(row, csv:)
         record = row.to_h
         return record if record.size == row.size
 
-        repeated = csv.headers.tally.find { |_, count| count > 1 }.first
-        named = repeated.nil? ? "line has more than one empty name" : "names #{repeated.inspect} more than once"
-        raise Error, "the header #{named}; read with headers: false to keep every field"
-      end
-
-      # Raises unless the row has one field for each header. `CSV` fills a short row up with nils, so only the text
-      # of a row ending in nil tells whether that field was there.
-      def verify_width(row, csv:)
-        width = csv.headers.size
-        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > width
-        return if row.header_row? || !row[-1].nil?
-
-        fields = split_fields(csv)
-        return if [fields.size, 1].max == width
-
-        raise Error, "row #{fields.inspect} has fewer fields than there are headers; " \
-                     "read with headers: false to keep ragged rows"
-      end
-
-      # Returns the fields of the line `csv` just read, as written.
-      def split_fields(csv)
-        dialect = options.slice(:col_sep, :quote_char, :liberal_parsing, :strip)
-        ::CSV.parse_line(csv.line, **dialect, row_sep: csv.row_sep).to_a
+        repeated = names.tally.max_by(&:last).first
+        raise Error, "the header #{names.inspect} repeats #{repeated.inspect}; " \
+                     "read with headers: false to keep every field"
       end
     end
     private_constant :Input
--- a/lib/mila/csv/callback.rb
+++ /dev/null
@@ -1,49 +0,0 @@
-module Mila
-  module CSV
-    # Callback carries the errors that the caller's converters and block raise out of a read as they are, apart from
-    # the errors `CSV` itself raises while reading.
-    module Callback # :nodoc:
-      OPTIONS = [:converters, :header_converters].freeze
-
-      # Failure carries the error the caller's code raised as its cause.
-      class Failure < StandardError
-      end
-
-      private_constant :OPTIONS
-
-      class << self
-        # Returns the reading options with each Proc converter wrapped, so what it raises arrives as a Failure.
-        def guard_options(options)
-          guarded = options.slice(*OPTIONS).transform_values { guard_converters(it) }
-          options.merge(guarded)
-        end
-
-        # Yields, raising a Failure in place of any StandardError.
-        def guard
-          begin
-            yield
-          rescue StandardError
-            raise Failure
-          end
-        end
-
-        private
-
-        def guard_converters(converters)
-          return converters.map { guard_converter(it) } if converters.is_a?(::Array)
-
-          guard_converter(converters)
-        end
-
-        # Keeps the converter's number of parameters, because `CSV` passes a FieldInfo by its arity.
-        def guard_converter(converter)
-          return converter unless converter.is_a?(Proc)
-          return ->(field) { guard { converter.call(field) } } if converter.arity == 1
-
-          ->(field, info) { guard { converter.call(field, info) } }
-        end
-      end
-    end
-    private_constant :Callback
-  end
-end
--- a/lib/mila/csv/input_methods.rb
+++ b/lib/mila/csv/input_methods.rb
@@ -14,14 +14,14 @@
       # Yields each record and returns the receiver, or returns the records as an `Enumerator::Lazy`, which
       # reads a String or Pathname anew each time and an IO from where it stands. With the default
       # `headers: true`, a record is a hash keyed by the header line's names as symbols; with `headers: false`,
-      # an array of fields. Takes any option of `CSV.new`. A row with more or fewer fields than the header
-      # raises. Blank lines are skipped; `skip_blanks: false` keeps them, as the empty fields of a file with one
-      # column.
+      # an array of fields. Takes any option of `CSV.new`. A row with fewer fields than the header has nil for the
+      # rest; one with more raises. Blank lines are skipped; `skip_blanks: false` keeps them.
       #
       # ```
       # "id,total\n1,20\n".each_csv_record.to_a                 # => [{id: "1", total: "20"}]
       # "Order ID\n1\n".each_csv_record.to_a                    # => [{order_id: "1"}]
       # "id,total\n1,20\n".each_csv_record(headers: false).to_a # => [["id", "total"], ["1", "20"]]
+      # "id,total\n1\n".each_csv_record.to_a                    # => [{id: "1", total: nil}]
       # "a\n1\n".each_csv_record(converters: :numeric).first    # => {a: 1}
       # Pathname("orders.csv").each_csv_record.first            # => {id: "1", total: "20"}
       #
@@ -29,7 +29,7 @@
       # # => raises Mila::CSV::Error, "row [\"1\", \"2\"] has more fields than there are headers"
       # ```
       def each_csv_record(**options, &block)
-        records = Input.for(self, **options).each.lazy
+        records = Input.new(self, **options).lazy
         return records unless block
 
         records.each(&block)
--- a/lib/mila/csv/error.rb
+++ b/lib/mila/csv/error.rb
@@ -6,7 +6,7 @@
     # [{}].to_csv # => raises Mila::CSV::Error, "first item {} has no fields to use as columns"
     #
     # "a,a\n1,2\n".each_csv_record.to_a
-    # # => raises Mila::CSV::Error, "the header names :a more than once; read with headers: false to keep every field"
+    # # => raises Mila::CSV::Error, "the header [:a, :a] repeats :a; read with headers: false to keep every field"
     #
     # Mila::CSV::Error.superclass # => Mila::Error
     # ```
--- a/test/mila/csv/input_test.rb
+++ b/test/mila/csv/input_test.rb
@@ -98,7 +98,7 @@
       end
 
       def test_repeated_header_names_raise
-        assert_equal "the header names :a more than once; read with headers: false to keep every field",
+        assert_equal "the header [:a, :a] repeats :a; read with headers: false to keep every field",
                      error_from { "a,a\n1,2\n".each_csv_record.to_a }.message
       end
 
@@ -139,16 +139,8 @@
                        error_from { "a\n1\n".each_csv_record(header_converters: failing).to_a })
       end
 
-      def test_given_headers_repeating_a_name_are_misuse
-        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: [:x, :x]) }
-      end
-
-      def test_empty_given_headers_are_misuse
-        assert_raises(ArgumentError) { "1\n".each_csv_record(headers: []) }
-      end
-
-      def test_given_headers_are_split_with_the_column_separator
-        assert_raises(ArgumentError) { "1\t2\n".each_tsv_record(headers: "x\tx") }
+      def test_given_headers_repeating_a_name_raise
+        assert_raises(Error) { "a,b\n1,2\n".each_csv_record(headers: [:x, :x]).to_a }
       end
 
       def test_given_headers_keep_other_separators
@@ -162,14 +154,6 @@
                      error_from { "a,b\n1,2,3\n".each_csv_record(headers: "x,y").to_a }.message
       end
 
-      def test_an_empty_string_of_headers_is_misuse
-        assert_raises(ArgumentError) { "a\n1\n".each_csv_record(headers: "") }
-      end
-
-      def test_a_malformed_string_of_headers_is_misuse
-        assert_raises(ArgumentError) { "a\n1\n".each_csv_record(headers: "x,\"y") }
-      end
-
       def test_header_names_keep_their_letters
         first = "Pr#{0xE9.chr(Encoding::UTF_8)}nom"
         second = [0x540D, 0x524D].pack("U*")
@@ -182,12 +166,8 @@
         assert_equal [{ "%": "1" }], "%\n1\n".each_csv_record.to_a
       end
 
-      def test_given_headers_with_a_blank_name_are_misuse
-        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: "x,") }
-      end
-
       def test_more_than_one_empty_header_name_raises
-        assert_equal "the header line has more than one empty name; read with headers: false to keep every field",
+        assert_equal "the header [:a, nil, nil] repeats nil; read with headers: false to keep every field",
                      error_from { "a,,\n1,2,3\n".each_csv_record.to_a }.message
       end
 
@@ -195,19 +175,11 @@
         assert_equal [{ total: "1", change: "2" }], "Total ($),% Change\n1,2\n".each_csv_record.to_a
       end
 
-      def test_given_headers_with_a_blank_string_are_misuse
-        assert_raises(ArgumentError) { "1\n".each_csv_record(headers: [" "]) }
-      end
-
       def test_blank_and_missing_header_names_are_both_empty
-        assert_equal "the header line has more than one empty name; read with headers: false to keep every field",
+        assert_equal "the header [nil, nil] repeats nil; read with headers: false to keep every field",
                      error_from { " ,\n1,2\n".each_csv_record.to_a }.message
       end
 
-      def test_given_headers_that_are_not_text_are_misuse
-        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: [1, 2]) }
-      end
-
       def test_return_headers_with_given_headers_ends
         assert_equal 3, Timeout.timeout(2) {
           "a,b\n1,2\n".each_csv_record(headers: %w[x y], return_headers: true).to_a
--- a/test/mila/csv/input_row_test.rb
+++ b/test/mila/csv/input_row_test.rb
@@ -9,21 +9,20 @@
 
       using Mila::Refinements::CSV
 
-      def test_short_row_raises
-        assert_equal 'row ["1"] has fewer fields than there are headers; read with headers: false to keep ragged rows',
-                     error_from { "a,b,c\n1\n".each_csv_record.to_a }.message
-      end
+      def test_short_row_has_nil_for_the_fields_it_lacks
+        records = "a,b,c\n1\n".each_csv_record
 
-      def test_short_row_under_given_headers_raises
-        assert_raises(Error) { "1\n".each_csv_record(headers: [:a, :b]).to_a }
+        assert_equal [{ a: "1", b: nil, c: nil }], records.to_a
       end
 
       def test_skips_blank_lines
         assert_equal [{ a: "1", b: "2" }], "a,b\n\n1,2\n".each_csv_record.to_a
       end
 
-      def test_blank_line_raises_without_skip_blanks
-        assert_raises(Error) { "a,b\n\n1,2\n".each_csv_record(skip_blanks: false).to_a }
+      def test_blank_line_is_an_empty_record_without_skip_blanks
+        records = "a,b\n\n1,2\n".each_csv_record(skip_blanks: false)
+
+        assert_equal({ a: nil, b: nil }, records.first)
       end
 
       def test_blank_line_is_an_empty_field_of_one_column_without_skip_blanks
@@ -46,10 +45,6 @@
         assert_equal [{ a: "1", b: nil }], records.to_a
       end
 
-      def test_short_row_after_a_skipped_line_raises
-        assert_raises(Error) { "a,b\n#,\n1\n".each_csv_record(skip_lines: /\A#/).to_a }
-      end
-
       def test_quoted_multiline_field_with_trailing_empty_field_is_not_short
         assert_equal [{ a: "x\ny", b: nil }], "a,b\n\"x\ny\",\n".each_csv_record.to_a
       end
@@ -61,10 +56,6 @@
         assert_equal [{ a: "1", b: nil }], records.to_a
       end
 
-      def test_short_tsv_row_raises
-        assert_raises(Error) { "a\tb\n1\n".each_tsv_record.to_a }
-      end
-
       def test_trailing_empty_field_of_crlf_lines_is_not_short
         assert_equal [{ a: "1", b: nil }], "a,b\r\n1,\r\n".each_csv_record.to_a
       end
@@ -85,10 +76,10 @@
         assert_equal [["a", "b"], ["1"]], records.to_a
       end
 
-      def test_blank_lines_are_kept_without_headers
+      def test_blank_lines_are_skipped_without_headers
         records = "a\n\n1\n".each_csv_record(headers: false)
 
-        assert_equal [["a"], [], ["1"]], records.to_a
+        assert_equal [["a"], ["1"]], records.to_a
       end
 
       def test_trailing_empty_field_under_liberal_parsing_is_not_short
@@ -102,11 +93,6 @@
 
         assert_equal [{ a: "1", b: nil }], records.to_a
       end
-
-      def test_short_row_with_a_given_row_sep_raises
-        assert_includes error_from { %("h","i"|"x"|).each_csv_record(row_sep: "|").to_a }.message,
-                        'row ["x"] has fewer fields'
-      end
     end
   end
 end
--- a/test/mila/csv/input_header_test.rb
+++ b/test/mila/csv/input_header_test.rb
@@ -9,19 +9,6 @@
 
       using Mila::Refinements::CSV
 
-      def test_rejects_headers_of_another_type
-        assert_equal "headers must be true, false, a String or an Array of Strings or Symbols, not 5",
-                     error_from { "a\n1\n".each_csv_record(headers: 5) }.message
-      end
-
-      def test_rejects_nil_headers
-        assert_raises(ArgumentError) { "a\n1\n".each_csv_record(headers: nil) }
-      end
-
-      def test_rejects_given_headers_that_differ_by_spaces
-        assert_raises(ArgumentError) { "1,2\n".each_csv_record(headers: ["a", " a"]) }
-      end
-
       def test_splits_string_headers_with_quote_char
         records = "1,2\n".each_csv_record(headers: "'x,y',z", quote_char: "'")
 
@@ -39,10 +26,6 @@
       def test_drops_the_dot_that_ends_an_abbreviation
         assert_equal [{ order_no: "1" }], "Order No.\n1\n".each_csv_record.to_a
       end
-
-      def test_rejects_string_headers_of_more_than_one_line
-        assert_raises(ArgumentError) { "1,2\n".each_csv_record(headers: "a,b\nc,d") }
-      end
     end
   end
 end
--- a/test/mila/csv/input_converter_test.rb
+++ b/test/mila/csv/input_converter_test.rb
@@ -15,11 +15,10 @@
         assert_raises(StopIteration) { "a\n1\n2\n3\n".each_csv_record(converters: [converter]).to_a }
       end
 
-      def test_converter_malformed_csv_error_passes_through
-        error = ::CSV::MalformedCSVError.new("mine", 7)
-        converter = ->(_field) { raise error }
+      def test_converter_that_calls_the_csv_malformed_raises_a_csv_error
+        converter = ->(_field) { raise ::CSV::MalformedCSVError.new("mine", 1) }
 
-        assert_same(error, error_from { "a\n1\n".each_csv_record(converters: converter).to_a })
+        assert_kind_of(Error, error_from { "a\n1\n".each_csv_record(converters: converter).to_a })
       end
 
       def test_converter_error_has_no_added_cause
@@ -74,12 +73,12 @@
         assert_raises(StopIteration) { "a\n1\n".each_csv_record(skip_lines: matcher).to_a }
       end
 
-      def test_block_malformed_csv_error_passes_through
+      def test_block_malformed_csv_error_is_kept_as_the_cause
         error = ::CSV::MalformedCSVError.new("mine", 7)
 
         failing = ->(_record) { raise error }
 
-        assert_same(error, error_from { "a\n1\n".each_csv_record(&failing) })
+        assert_same(error, error_from { "a\n1\n".each_csv_record(&failing) }.cause)
       end
     end
   end
```

---

### Patch 2: `02-write-by-the-shape-of-the-first-item.patch` — write by the shape of the first item; delete `Heading` and `ValueLine`

```diff
--- a/lib/mila/csv/item.rb
+++ b/lib/mila/csv/item.rb
@@ -1,170 +1,123 @@
+require "csv"
 require "json"
 
 module Mila
   module CSV
-    # Item reads the field names and values of one item written as CSV, nested hashes, structs and data objects
-    # flattened into dotted names.
+    # Item is one item of a written collection: a record, whose fields have names; a row, which is an array of
+    # cells; or a single value. The records nested in a record are flattened into dotted names, and whatever else
+    # nests in a cell is written as JSON.
     class Item # :nodoc:
-      NAME_SOURCES = [:keys, :headers, :members].freeze
-      VALUE_SOURCES = [:values, :deconstruct].freeze
       MAX_DEPTH = 100
-      # Told apart from a field whose text is "{}" by its identity.
-      EMPTY = (+"{}").freeze
-      private_constant :NAME_SOURCES, :VALUE_SOURCES, :MAX_DEPTH, :EMPTY
+      private_constant :MAX_DEPTH
 
-      attr_reader :object, :fields
+      # What the item is written as: a :record by the names of its fields, a :row as it is, or a :value as one
+      # cell.
+      attr_reader :object, :shape
+
+      # Returns whether `object` has named fields: a hash, a struct, a data object or a CSV row.
+      def self.record?(object)
+        object in ::Hash | ::Struct | ::Data | ::CSV::Row
+      end
 
-      # Reads the names and values of a struct or data object from its hash, since its own members may be called
-      # `keys` or `values`.
       def initialize(object)
         @object = object
-        @source = object.is_a?(::Struct) || object.is_a?(::Data) ? object.to_h : object
-        @fields = named? ? read_fields : nil
+        @shape = find_shape
+        @fields = read_fields if shape == :record
         freeze
       end
 
-      # Returns whether the item holds its values by position.
-      def positional?
-        object.is_a?(::Array)
-      end
-
-      # Returns whether the item has fields: an array, a hash, a struct, a data object or a CSV row.
-      def structured?
-        positional? || named?
-      end
-
-      # Returns whether the item is an array of nothing but Strings and Symbols, as a header row is.
-      def text?
-        positional? && object.all? { it in ::String | ::Symbol }
-      end
-
-      # Returns the field names of the item as symbols.
+      # Returns the names of the record's fields as symbols, or nil when the item has none.
       def field_names
-        positional? ? object.map(&:to_sym) : named_fields.map(&:first)
+        @fields&.keys
       end
 
-      # Returns the field values of the item.
-      def values
-        positional? ? object.map { cell_for(it) } : named_fields.map(&:last)
+      # Returns the row as its cells.
+      def cells
+        object.map { cell_for(it) }
       end
 
-      # Returns the item as one cell of a line of values.
-      def value
+      # Returns the item as one cell.
+      def cell
         cell_for(object)
       end
 
-      # Returns the values of the fields called `names`, in that order.
-      def pick_values(*names)
-        named_fields.to_h.values_at(*names)
+      # Returns the cells of the fields called `names`, in that order, blank where the record has no such field.
+      def pick_cells(names)
+        @fields.values_at(*names).map { cell_for(it) }
       end
 
-      # Returns the names of the fields that have no place among `field_names`. A nil or empty nested hash stands for
-      # the fields of a nested hash.
-      def find_extra_names(field_names)
-        extra = named_fields.reject { |name, value| blank_nested?(value) && nested_name?(name, field_names:) }
-        extra.map(&:first) - field_names
+      # Returns the names of the fields that are not among `names`. A nil or empty field stands for the record
+      # nested under its name.
+      def find_extra_names(names)
+        extra = field_names - names
+        extra.reject { |name| blank?(name) && names.any? { it.start_with?("#{name}.") } }
       end
 
       private
 
-      def blank_nested?(value)
-        value.nil? || value.equal?(EMPTY)
-      end
+      def find_shape
+        return :record if Item.record?(object)
 
-      def nested_name?(name, field_names:)
-        field_names.any? { it.start_with?("#{name}.") }
+        object.is_a?(::Array) ? :row : :value
       end
 
-      def named?
-        NAME_SOURCES.any? { @source.respond_to?(it) } && VALUE_SOURCES.any? { @source.respond_to?(it) }
-      end
-
-      def named_fields
-        fields or raise Error, "cannot write #{object.inspect} (#{object.class}) as a CSV row; " \
-                               "expected a Hash, Array, Struct, Data or CSV::Row"
+      def blank?(name)
+        @fields[name].nil? || @fields[name] == {}
       end
 
       def read_fields
-        names = read(NAME_SOURCES)
-        verify_names(names)
-        values = read(VALUE_SOURCES)
-        reject_mismatch(names, values:)
-        pairs = names.zip(values)
-        verify_unique(pairs.flat_map { |name, value| flatten(value, under: name.to_sym) })
-      end
-
-      def reject_mismatch(names, values:)
-        return if names.size == values.size
-
-        counts = [count_out(names, noun: "field name"), count_out(values, noun: "value")]
-        raise Error, "item #{object.inspect} has #{counts.join(" but ")}"
-      end
-
-      def count_out(list, noun:)
-        "#{list.size} #{noun}#{"s" unless list.size == 1}"
-      end
-
-      def verify_unique(fields)
-        names = fields.map(&:first)
-        return fields if names.uniq.size == names.size
+        own_pairs = pairs_of(object)
+        pairs = flatten_pairs(own_pairs)
+        fields = pairs.to_h
+        return fields if fields.size == pairs.size
 
-        repeated = names.tally.max_by(&:last).first
+        repeated = pairs.map(&:first).tally.max_by(&:last).first
         raise Error, "item #{object.inspect} has the field name #{repeated.inspect} more than once"
       end
 
-      def read(sources)
-        @source.public_send(sources.find { @source.respond_to?(it) })
-      end
-
-      def verify_names(names)
-        others = names.reject { it.is_a?(::Symbol) || it.is_a?(::String) }
-        return names if others.empty?
-
-        raise Error, "item #{object.inspect} has field names that are not text: #{others.inspect}"
-      end
-
-      def flatten(value, under:, depth: 2)
+      # Returns the names and values of a record, or nil for anything else.
+      def pairs_of(value)
         case value
-        when ::Struct, ::Data then flatten(value.to_h, under:, depth:)
-        when ::Hash then value.empty? ? [[under, EMPTY]] : flatten_fields(value, under:, depth:)
-        else [[under, cell_for(value)]]
+        in ::CSV::Row then value.headers.zip(value.fields)
+        in ::Hash | ::Struct | ::Data then value.to_h.to_a
+        else nil
         end
       end
 
-      def flatten_fields(hash, under:, depth:)
-        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH
-
-        verify_names(hash.keys)
-        hash.flat_map { |key, inner| flatten(inner, under: :"#{under}.#{key}", depth: depth + 1) }
+      def flatten_pairs(pairs, under: nil, depth: 1)
+        verify_depth(depth)
+        pairs.flat_map do |name, value|
+          name = under ? :"#{under}.#{name}" : :"#{name}"
+          nested = pairs_of(value).to_a
+          nested.empty? ? [[name, value]] : flatten_pairs(nested, under: name, depth: depth + 1)
+        end
       end
 
       def cell_for(value)
-        case value
-        when ::Hash then value.empty? ? EMPTY : generate_json(value)
-        when ::Array, ::Set, ::Struct, ::Data then generate_json(value)
-        else value
-        end
-      end
+        return value unless value in ::Hash | ::Array | ::Set | ::Struct | ::Data
 
-      def generate_json(value)
         begin
-          prepared_value = prepare_json(value, depth: 1)
-          ::JSON.generate(prepared_value)
+          prepared = prepare_json(value, depth: 1)
+          ::JSON.generate(prepared)
         rescue ::JSON::GeneratorError => e
           raise Error, "item #{object.inspect} cannot be written as JSON: #{e.message}"
         end
       end
 
       def prepare_json(value, depth:)
-        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH
-
+        verify_depth(depth)
         case value
-        when ::Struct, ::Data then prepare_json(value.to_h, depth:)
-        when ::Hash then value.transform_values { prepare_json(it, depth: depth + 1) }
-        when ::Array, ::Set then value.map { prepare_json(it, depth: depth + 1) }
+        in ::Struct | ::Data then prepare_json(value.to_h, depth:)
+        in ::Hash then value.transform_values { prepare_json(it, depth: depth + 1) }
+        in ::Array | ::Set then value.map { prepare_json(it, depth: depth + 1) }
         else value
         end
       end
+
+      # Raises for an item that nests too deep to be anything but one that contains itself.
+      def verify_depth(depth)
+        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH
+      end
     end
     private_constant :Item
   end
--- a/lib/mila/csv/layout.rb
+++ b/lib/mila/csv/layout.rb
@@ -1,109 +1,55 @@
 module Mila
   module CSV
-    # Layout is what the first record of a collection decides about how the whole collection is written: its
-    # columns, its header row, and whether it is itself the header row. Every later item is checked against it.
+    # Layout is what the first item of a collection decides about how the whole collection is written: records by
+    # the names of their fields, rows as they are, or values as one line. Every later item has to be the same.
     class Layout # :nodoc:
-      # The fields a later item is written by, in column order; none when the columns have no names.
-      attr_reader :field_names
+      # The header row: the given names, or else the field names of the first record.
+      attr_reader :names
 
-      def initialize(first, heading:)
-        @first = first
-        @heading = heading
-        verify_width
-        @field_names = find_field_names
-        @positions = find_positions
-        freeze
-      end
-
-      # Returns the names a header row has: the given names or the field names.
-      def column_names
-        @heading.given_names || field_names
-      end
-
-      # Returns whether the first item is the header row rather than data.
-      def header_item?
-        @first.positional? && (@heading.first_item_names? || (@first.text? && given_field_names?))
-      end
-
-      # Returns the header row, or raises when the columns have no names.
-      def header_row
-        return column_names if column_names.any?
+      def initialize(first, names:)
+        raise Error, "first item #{first.object.inspect} has no fields to use as columns" if first.field_names == []
 
-        raise Error, "first item #{@first.object.inspect} has no names to use as table headers; " \
-                     "pass headers: true or an Array"
+        @first = first
+        @picked = !names.nil?
+        @names = names || first.field_names
+        @keys = @names&.map { :"#{it}" }
+        @line = []
       end
 
-      # Returns the row the first item is written as, unless it is the header row.
-      def first_row
-        @first.positional? ? @first.values : @first.pick_values(*field_names)
+      # Yields the row that `item` is written as, or keeps a value for the line.
+      def add(item)
+        verify_shape(item)
+        verify_columns(item)
+        case item.shape
+        in :record then yield item.pick_cells(@keys)
+        in :row then yield item.cells
+        in :value then @line << item.cell
+        end
       end
 
-      # Returns the row a later item is written as, or raises when it does not fit the first item's columns.
-      def row_for(item)
-        reject_value(item)
-        return build_positional_row(item) if item.positional?
-        return item.values if item.field_names == field_names
-
-        extra = item.find_extra_names(field_names)
-        return item.pick_values(*field_names) if extra.empty?
-
-        raise Error, "item #{item.object.inspect} has fields #{extra.inspect} that the first item has no column for"
+      # Yields the line of values, if that is what the items were.
+      def finish
+        yield @line if @first.shape == :value
       end
 
       private
 
-      def verify_width
-        first_text = @first.object.inspect
-        raise Error, "first item #{first_text} has no fields to use as columns" if @first.values.empty?
-        return if [nil, @first.values.size].include?(@heading.given_names&.size)
-
-        raise Error, "headers #{@heading.given.inspect} do not fit the fields of the first item, #{first_text}"
-      end
-
-      def find_field_names
-        return verify_header_item if @first.positional? && @heading.first_item_names?
-        return @heading.given_names if @heading.given_names && (@first.positional? || given_field_names?)
-
-        @first.positional? ? [] : @first.field_names
-      end
-
-      # Returns whether the given names are the first item's own, in any order.
-      def given_field_names?
-        @heading.given_names&.sort == @first.field_names.sort
-      end
-
-      def verify_header_item
-        first_text = @first.object.inspect
-        unless @first.text?
-          raise Error, "first item #{first_text} was taken as headers; pass headers: false to write it as data"
-        end
-
-        name, count = @first.field_names.tally.max_by(&:last)
-        raise Error, "header row #{first_text} names #{name.inspect} more than once" if count > 1
+      def verify_shape(item)
+        return if item.shape == @first.shape
 
-        @first.field_names
+        raise Error, "item #{item.object.inspect} is a #{item.shape}, " \
+                     "but the first item, #{@first.object.inspect}, is a #{@first.shape}"
       end
 
-      # Returns where in a positional row each column is.
-      def find_positions
-        return field_names.each_index.to_a unless header_item?
-
-        column_names.map { @first.field_names.index(it) }
-      end
+      # A field that a record lacks is blank, but a field with no column raises rather than be left out, unless
+      # the names were given, which picks the columns.
+      def verify_columns(item)
+        return if @picked || item.shape != :record
 
-      def reject_value(item)
-        return if item.structured?
+        extra = item.find_extra_names(@keys)
+        return if extra.empty?
 
-        raise Error, "item #{item.object.inspect} is a value, but the first item, #{@first.object.inspect}, is a record"
-      end
-
-      def build_positional_row(item)
-        values = item.values
-        width = field_names.size
-        return values if width.zero?
-        return values.values_at(*@positions) if values.size <= width
-
-        raise Error, "item #{item.object.inspect} has more values than the first item has columns"
+        raise Error, "item #{item.object.inspect} has fields #{extra.inspect} that the first item has no column for"
       end
     end
     private_constant :Layout
--- a/lib/mila/csv/row_sequence.rb
+++ b/lib/mila/csv/row_sequence.rb
@@ -1,63 +1,46 @@
 module Mila
   module CSV
-    # RowSequence is the rows one write of a Document produces: the header row, if written, then a row for each
-    # item, or a single line when the items are values. It reads the source once, and its first item decides
-    # between a Layout and a ValueLine.
+    # RowSequence is the rows one write of a Document produces: the header row, if there is one, then the rows of
+    # the Layout that the first item decides. It reads the source once.
     class RowSequence # :nodoc:
       include Enumerable
 
-      def initialize(source, heading:)
+      def initialize(source, names:, headed:)
         @source = source
-        @heading = heading
+        @names = names
+        @headed = headed
       end
 
-      # Returns the names the header row has, reading no more than the first item.
+      # Returns the names of the columns, reading no more than the first item.
       def column_names
-        first = @source.first(1)
-        return @heading.given_names.to_a if first.empty?
+        first = @source.each_entry.first(1)
+        return @names.to_a if first.empty?
 
         first_item = Item.new(first.first)
-        build_form(first_item).column_names
+        Layout.new(first_item, names: @names).names.to_a
       end
 
       def each(&)
-        @form = nil
-        @source.each do |*values|
-          item = Item.new(values.size == 1 ? values.first : values)
-          add(item, &)
+        layout = nil
+        @source.each_entry do
+          item = Item.new(it)
+          layout ||= start(item, &)
+          layout.add(item, &)
         end
-        finish(&)
+        layout ? layout.finish(&) : write_header(@names, &)
         self
       end
 
       private
 
-      def build_form(first)
-        (first.structured? ? Layout : ValueLine).new(first, heading: @heading)
+      def start(first, &)
+        layout = Layout.new(first, names: @names)
+        write_header(layout.names, &)
+        layout
       end
 
-      def add(item, &)
-        case @form
-        in nil then start(item, &)
-        in ValueLine then @form.add(item)
-        in Layout then yield @form.row_for(item)
-        end
-      end
-
-      def start(item)
-        @form = build_form(item)
-        return if @form.is_a?(ValueLine)
-
-        yield @form.header_row if @heading.written?
-        yield @form.first_row unless @form.header_item?
-      end
-
-      def finish
-        case @form
-        in ValueLine then yield @form.to_a
-        in nil if @heading.written? && @heading.given_names then yield @heading.given_names
-        else nil
-        end
+      def write_header(names)
+        yield names if @headed && names
       end
     end
     private_constant :RowSequence
--- a/lib/mila/csv/document.rb
+++ b/lib/mila/csv/document.rb
@@ -3,7 +3,8 @@
 
 module Mila
   module CSV
-    # Document writes a collection as CSV to a string, an IO or a `CSV::Table`.
+    # Document writes a collection as CSV to a string, an IO or a `CSV::Table`. A field that an item lacks is blank,
+    # and a field with no column raises rather than be left out.
     #
     # ```
     # document = Mila::CSV::Document.for([{ id: 1, total: 20 }, { id: 2, total: 35 }])
@@ -14,45 +15,36 @@
     # ```
     #
     class Document < Data.define(:source, :headers, :options)
-      # Returns a document for `source`, a collection or one `CSV::Row`, taking any writing option of `CSV.new`.
-      # Columns follow the field order of the first item; given headers rename them, or pick them when they are the
-      # first item's own names; a first row of other names is data.
+      # Returns a document for `source`, a collection or one record, taking any writing option of `CSV.new`. The
+      # first item decides the columns: the field names of a record, or none for a row, which is written as it is.
+      # Given headers pick the columns of records and are written above rows.
       #
       # ```
       # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
       #
-      # Mila::CSV::Document.for(orders).to_s                             # => "id,total\n1,20\n2,35\n"
-      # Mila::CSV::Document.for(orders, headers: false).to_s             # => "1,20\n2,35\n"
-      # Mila::CSV::Document.for(orders, headers: [:order, :amount]).to_s # => "order,amount\n1,20\n2,35\n"
-      # Mila::CSV::Document.for(orders, headers: [:total, :id]).to_s     # => "total,id\n20,1\n35,2\n"
-      # Mila::CSV::Document.for(orders, write_headers: false).to_s       # => "1,20\n2,35\n"
-      # Mila::CSV::Document.for(orders, col_sep: ";").to_s               # => "id;total\n1;20\n2;35\n"
-      # Mila::CSV::Document.for([]).to_s                                 # => ""
+      # Mila::CSV::Document.for(orders).to_s                       # => "id,total\n1,20\n2,35\n"
+      # Mila::CSV::Document.for(orders, headers: false).to_s       # => "1,20\n2,35\n"
+      # Mila::CSV::Document.for(orders, headers: [:total]).to_s    # => "total\n20\n35\n"
+      # Mila::CSV::Document.for(orders, write_headers: false).to_s # => "1,20\n2,35\n"
+      # Mila::CSV::Document.for(orders, col_sep: ";").to_s         # => "id;total\n1;20\n2;35\n"
+      # Mila::CSV::Document.for({ id: 1, total: 20 }).to_s         # => "id,total\n1,20\n"
+      # Mila::CSV::Document.for([]).to_s                           # => ""
       #
-      # Mila::CSV::Document.for([[:id, :total], [1, 20]], headers: [:a, :b]).to_s # => "a,b\nid,total\n1,20\n"
+      # Mila::CSV::Document.for([[1, 20], [2, 35]], headers: [:id, :total]).to_s # => "id,total\n1,20\n2,35\n"
       #
       # Mila::CSV::Document.for(orders, headers: nil)
-      # # => raises ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not nil"
+      # # => raises ArgumentError, "headers must be true, false or an Array of names, not nil"
       # ```
       def self.for(source, headers: true, **options)
-        case source
-        in ::CSV::Row then new(source: [source], headers:, options:)
-        in ::CSV::Table then for_table(source, headers:, **options)
-        else new(source:, headers:, options:)
-        end
+        source = [source] if Item.record?(source)
+        new(source:, headers:, options:)
       end
 
-      # Returns the document for the rows of `table`, whose headers are written even when it has no rows.
-      def self.for_table(table, headers:, **options)
-        rows = table.by_row.lazy.reject(&:header_row?)
-        headers = table.headers if headers == true && rows.none? && table.headers.any?
-        new(source: rows, headers:, options:)
-      end
-      private_class_method :for_table
-
-      def initialize(headers:, **members) # :nodoc:
-        heading_options = members.fetch(:options, {}).slice(:write_headers)
-        @heading = Heading.for(headers, **heading_options)
+      def initialize(headers:, **) # :nodoc:
+        unless headers in true | false | ::Array
+          raise ArgumentError, "headers must be true, false or an Array of names, not #{headers.inspect}"
+        end
+
         super
       end
 
@@ -61,10 +53,9 @@
       #
       # ```
       # Mila::CSV::Document.for([{ id: 1, total: 20 }]).column_names                    # => [:id, :total]
-      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).column_names                  # => [:id, :total]
-      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:a, :b]).column_names # => [:a, :b]
-      # Mila::CSV::Document.for([1, 2]).column_names                                    # => []
-      # Mila::CSV::Document.for([[1, 20]], headers: false).column_names                 # => []
+      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:total]).column_names # => [:total]
+      # Mila::CSV::Document.for([[1, 20]], headers: [:id, :total]).column_names         # => [:id, :total]
+      # Mila::CSV::Document.for([[1, 20]]).column_names                                 # => []
       # Mila::CSV::Document.for([]).column_names                                        # => []
       # ```
       def column_names
@@ -94,36 +85,34 @@
       # Mila::CSV::Document.for([{ id: 1, total: 20 }, { total: 35, id: 2 }, { total: 50 }]).to_s
       # # => "id,total\n1,20\n2,35\n,50\n"
       #
-      # Mila::CSV::Document.for([[1, 20]]).to_s
-      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
+      # Mila::CSV::Document.for([{ id: 1 }, { id: 2, total: 35 }]).to_s
+      # # => raises Mila::CSV::Error,
+      # #    "item {id: 2, total: 35} has fields [:total] that the first item has no column for"
       # ```
       def to_s
         write(StringIO.new).string
       end
 
-      # Returns the collection as a `CSV::Table`, whose headers are the given headers or the field names of the
-      # first hash, struct or data object, even with `headers: false`.
+      # Returns the collection as a `CSV::Table`, whose headers are the first row written: the given headers, the
+      # field names of the first record, or else the first row itself.
       #
       # ```
       # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
       #
       # Mila::CSV::Document.for(orders).to_table[:total]              # => [20, 35]
       # Mila::CSV::Document.for(orders, headers: false).to_table.to_a # => [[:id, :total], [1, 20], [2, 35]]
-      # Mila::CSV::Document.for([1, 2]).to_table
-      # # => raises Mila::CSV::Error, "the first item, 1, is a value, so there are no columns to make a table from"
-      # Mila::CSV::Document.for([[:id], [1]], headers: false).to_table
-      # # => raises Mila::CSV::Error,
-      # #    "first item [:id] has no names to use as table headers; pass headers: true or an Array"
+      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).to_table[:total] # => [20]
       # ```
       def to_table
-        header_row, *body = RowSequence.new(source, heading: @heading.for_table).to_a
+        header_row, *body = rows(headed: true).to_a
         ::CSV::Table.new(body.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
       end
 
       private
 
-      def rows
-        RowSequence.new(source, heading: @heading)
+      def rows(headed: headers != false && options.fetch(:write_headers, true))
+        names = headers if headers.is_a?(::Array)
+        RowSequence.new(source, names:, headed:)
       end
     end
   end
--- a/lib/mila/csv/heading.rb
+++ /dev/null
@@ -1,49 +0,0 @@
-module Mila
-  module CSV
-    # Heading is what the `headers` and `write_headers` options say about the header row of a written collection:
-    # where its names come from, whether it is written, and whether it is for a table, which always has one.
-    class Heading < Data.define(:given, :written, :table) # :nodoc:
-      alias written? written
-      alias table? table
-
-      # Returns the heading for `headers`: true, false or an Array of names, each named once.
-      def self.for(headers, write_headers: true)
-        verify_headers(headers)
-        new(given: headers, written: headers != false && write_headers, table: false)
-      end
-
-      def self.verify_headers(headers)
-        return if headers in true | false
-
-        unless headers.is_a?(::Array) && headers.any? && headers.all? { it in String | Symbol }
-          raise ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not #{headers.inspect}"
-        end
-        return if headers.uniq(&:to_sym).size == headers.size
-
-        raise ArgumentError, "headers must name each column once, not #{headers.inspect}"
-      end
-      private_class_method :verify_headers
-
-      # Returns the given names as symbols, or nil when the first item decides them.
-      def given_names
-        given.map(&:to_sym) if given.is_a?(::Array)
-      end
-
-      # Returns whether the names are those of the first item, which is a header row when it is an array.
-      def first_item_names?
-        given == true
-      end
-
-      # Returns whether an array that comes first is data rather than a header row.
-      def first_item_data?
-        given == false
-      end
-
-      # Returns the same heading for a table.
-      def for_table
-        with(written: true, table: true)
-      end
-    end
-    private_constant :Heading
-  end
-end
--- a/lib/mila/csv/value_line.rb
+++ /dev/null
@@ -1,41 +0,0 @@
-module Mila
-  module CSV
-    # ValueLine is the one line a collection of values is written as, when its first item is not a record.
-    class ValueLine # :nodoc:
-      def initialize(first, heading:)
-        @first = first
-        @values = [first.value]
-        raise Error, "headers name columns, but the first item, #{first_text}, is a value" if heading.given_names
-        return unless heading.table?
-
-        raise Error, "the first item, #{first_text}, is a value, so there are no columns to make a table from"
-      end
-
-      # Returns no names, since the values are not columns.
-      def column_names
-        []
-      end
-
-      # Adds the value of a later item, or raises when it is a record.
-      def add(item)
-        if item.structured?
-          raise Error, "item #{item.object.inspect} is a record, but the first item, #{first_text}, is a value"
-        end
-
-        @values << item.value
-      end
-
-      # Returns the values, one for each item.
-      def to_a
-        @values
-      end
-
-      private
-
-      def first_text
-        @first.object.inspect
-      end
-    end
-    private_constant :ValueLine
-  end
-end
--- a/sig/lib/mila/csv/document.rbs
+++ b/sig/lib/mila/csv/document.rbs
@@ -1,6 +1,6 @@
 module Mila
   module CSV
-    type headers = bool | Array[interned]
+    type headers = bool | Array[untyped]
 
     type io = IO | StringIO
 
@@ -13,9 +13,9 @@
 
       def initialize: (source: ::Enumerable[untyped], headers: headers, options: Hash[Symbol, untyped]) -> void
 
-      def self.for: (::Enumerable[untyped] source, ?headers: headers, **untyped options) -> instance
+      def self.for: (untyped source, ?headers: headers, **untyped options) -> instance
 
-      def column_names: () -> Array[Symbol]
+      def column_names: () -> Array[untyped]
 
       def write: [T < io] (T io) -> T
 
--- a/test/mila/csv/item_test.rb
+++ b/test/mila/csv/item_test.rb
@@ -11,42 +11,46 @@
       Point = Struct.new(:x, :y)
       Pixel = Data.define(:x, :y)
 
-      class Pairs
-        attr_reader :keys, :values
-
-        def initialize(keys, values:)
-          @keys = keys
-          @values = values
-        end
-      end
-
       def row
         ::CSV::Row.new(["x", "y"], [1, 2])
       end
 
-      def test_structured_of_hash
+      def test_shape_of_hash
         item = Item.new({ x: 1 })
 
-        assert_predicate item, :structured?
+        assert_equal :record, item.shape
       end
 
-      def test_structured_of_array
-        item = Item.new([1, 2])
+      def test_shape_of_struct
+        point = Point.new(1, 2)
+        item = Item.new(point)
 
-        assert_predicate item, :structured?
+        assert_equal :record, item.shape
       end
 
-      def test_structured_of_struct
-        point = Point.new(1, 2)
-        item = Item.new(point)
+      def test_shape_of_data
+        pixel = Pixel.new(1, 2)
+        item = Item.new(pixel)
 
-        assert_predicate item, :structured?
+        assert_equal :record, item.shape
       end
 
-      def test_structured_of_unsupported_item
+      def test_shape_of_csv_row
+        item = Item.new(row)
+
+        assert_equal :record, item.shape
+      end
+
+      def test_shape_of_array
+        item = Item.new([1, 2])
+
+        assert_equal :row, item.shape
+      end
+
+      def test_shape_of_anything_else
         item = Item.new(1)
 
-        refute_predicate item, :structured?
+        assert_equal :value, item.shape
       end
 
       def test_field_names_of_hash
@@ -55,15 +59,10 @@
         assert_equal [:x, :y], item.field_names
       end
 
-      def test_field_names_names_field_names_that_are_not_text
-        assert_equal 'item {1 => "a"} has field names that are not text: [1]',
-                     error_from { Item.new({ 1 => "a" }).field_names }.message
-      end
-
-      def test_field_names_of_array
-        item = Item.new(["x", "y"])
+      def test_field_names_that_are_not_text_are_named_as_written
+        item = Item.new({ 1 => "a", nil => "b" })
 
-        assert_equal [:x, :y], item.field_names
+        assert_equal [:"1", :""], item.field_names
       end
 
       def test_field_names_of_struct
@@ -86,111 +85,101 @@
         assert_equal [:x, :y], item.field_names
       end
 
-      def test_field_names_of_unsupported_item
-        assert_raises(Error) { Item.new(1).field_names }
-      end
-
-      def test_values_of_hash
-        item = Item.new({ x: 1, y: 2 })
+      def test_field_names_of_array
+        item = Item.new(["x", "y"])
 
-        assert_equal [1, 2], item.values
+        assert_nil item.field_names
       end
 
-      def test_values_of_array
-        item = Item.new([1, 2])
+      def test_field_names_of_value
+        item = Item.new(1)
 
-        assert_equal [1, 2], item.values
+        assert_nil item.field_names
       end
 
-      def test_values_of_struct
-        point = Point.new(1, 2)
-        item = Item.new(point)
-
-        assert_equal [1, 2], item.values
+      def test_repeated_field_name_raises
+        assert_equal 'item {"x" => 1, x: 2} has the field name :x more than once',
+                     error_from { Item.new({ "x" => 1, x: 2 }) }.message
       end
 
-      def test_values_of_data
-        pixel = Pixel.new(1, 2)
-        item = Item.new(pixel)
+      def test_csv_row_that_repeats_a_header_raises
+        repeated = ::CSV::Row.new(["x", "x"], [1, 2])
 
-        assert_equal [1, 2], item.values
+        assert_raises(Error) { Item.new(repeated) }
       end
 
-      def test_values_of_csv_row
-        item = Item.new(row)
+      def test_cells_of_array
+        item = Item.new([1, [2, 3]])
 
-        assert_equal [1, 2], item.values
+        assert_equal [1, "[2,3]"], item.cells
       end
 
-      def test_pick_values_of_hash
-        values = Item.new({ x: 1, y: 2 }).pick_values(:y, :x)
+      def test_cell_of_value
+        item = Item.new(1)
 
-        assert_equal [2, 1], values
+        assert_equal 1, item.cell
       end
 
-      def test_pick_values_of_hash_with_string_keys
-        values = Item.new({ "x" => 1, "y" => 2 }).pick_values(:y, :x)
+      def test_cell_of_set
+        item = Item.new(Set[1, 2])
 
-        assert_equal [2, 1], values
+        assert_equal "[1,2]", item.cell
       end
 
-      def test_pick_values_of_struct
-        point = Point.new(1, 2)
-        values = Item.new(point).pick_values(:y, :x)
+      def test_pick_cells_of_hash
+        cells = Item.new({ x: 1, y: 2 }).pick_cells([:y, :x])
 
-        assert_equal [2, 1], values
+        assert_equal [2, 1], cells
       end
 
-      def test_pick_values_of_a_missing_name
-        values = Item.new({ x: 1 }).pick_values(:y, :x)
+      def test_pick_cells_of_hash_with_string_keys
+        cells = Item.new({ "x" => 1, "y" => 2 }).pick_cells([:y, :x])
 
-        assert_equal [nil, 1], values
+        assert_equal [2, 1], cells
       end
 
-      def test_values_names_an_unsupported_item
-        assert_equal "cannot write nil (NilClass) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row",
-                     error_from { Item.new(nil).values }.message
-      end
+      def test_pick_cells_of_struct
+        point = Point.new(1, 2)
+        cells = Item.new(point).pick_cells([:y, :x])
 
-      def test_values_raises_a_mila_error
-        assert_kind_of(Mila::Error, error_from { Item.new(nil).values })
+        assert_equal [2, 1], cells
       end
 
-      def test_positional_for_array
-        item = Item.new([1, 2])
+      def test_pick_cells_of_csv_row
+        cells = Item.new(row).pick_cells([:y, :x])
 
-        assert_predicate item, :positional?
+        assert_equal [2, 1], cells
       end
 
-      def test_not_positional_for_hash
-        item = Item.new({ x: 1 })
+      def test_pick_cells_of_a_missing_name
+        cells = Item.new({ x: 1 }).pick_cells([:y, :x])
 
-        refute_predicate item, :positional?
+        assert_equal [nil, 1], cells
       end
 
-      def test_not_positional_for_csv_row
-        item = Item.new(row)
+      def test_find_extra_names
+        names = Item.new({ x: 1, y: 2 }).find_extra_names([:x])
 
-        refute_predicate item, :positional?
+        assert_equal [:y], names
       end
 
-      def test_more_values_than_names_raises
-        pairs = Pairs.new([:a], values: [1, 2])
+      def test_find_extra_names_takes_nil_for_a_nested_record
+        names = Item.new({ buyer: nil }).find_extra_names([:"buyer.name"])
 
-        assert_equal "item #{pairs.inspect} has 1 field name but 2 values", error_from { Item.new(pairs) }.message
+        assert_empty names
       end
 
-      def test_fewer_values_than_names_raises
-        pairs = Pairs.new([:a, :b], values: [1])
+      def test_find_extra_names_takes_an_empty_hash_for_a_nested_record
+        names = Item.new({ buyer: {} }).find_extra_names([:"buyer.name"])
 
-        assert_equal "item #{pairs.inspect} has 2 field names but 1 value", error_from { Item.new(pairs) }.message
+        assert_empty names
       end
 
       def test_data_with_a_member_called_values_keeps_every_member
         series = Data.define(:id, :values).new(1, [7, 8])
         item = Item.new(series)
 
-        assert_equal [1, "[7,8]"], item.values
+        assert_equal [1, "[7,8]"], item.pick_cells([:id, :values])
       end
 
       def test_struct_with_a_member_called_headers_keeps_its_names
@@ -204,7 +193,7 @@
         record = Data.define(:name, :keys).new("u", nil)
         item = Item.new(record)
 
-        assert_equal ["u", nil], item.values
+        assert_equal ["u", nil], item.pick_cells([:name, :keys])
       end
     end
   end
--- a/test/mila/csv/item_nesting_test.rb
+++ b/test/mila/csv/item_nesting_test.rb
@@ -31,10 +31,10 @@
         assert_equal [:id, :"buyer.name"], item.field_names
       end
 
-      def test_pick_values_of_nested_hash
-        values = Item.new({ id: 1, buyer: { name: "a" } }).pick_values(:"buyer.name", :id)
+      def test_pick_cells_of_nested_hash
+        cells = Item.new({ id: 1, buyer: { name: "a" } }).pick_cells([:"buyer.name", :id])
 
-        assert_equal ["a", 1], values
+        assert_equal ["a", 1], cells
       end
 
       def test_nested_field_missing_from_the_first_item_raises
@@ -123,9 +123,8 @@
         assert_equal "a\n\"{\"\"x\"\":1}\"\n", [["a"], [Struct.new(:x).new(1)]].to_csv
       end
 
-      def test_nested_field_names_that_are_not_text_raise
-        assert_equal "item {a: {1 => 2}} has field names that are not text: [1]",
-                     error_from { { a: { 1 => 2 } }.to_csv }.message
+      def test_nested_field_names_that_are_not_text_are_named_as_written
+        assert_equal "a.1\n2\n", { a: { 1 => 2 } }.to_csv
       end
 
       def test_nested_name_repeating_a_dotted_key_raises
--- a/test/mila/csv/heading_test.rb
+++ /dev/null
@@ -1,74 +0,0 @@
-require_relative "../../test_helper"
-
-module Mila
-  module CSV
-    class HeadingTest < ::Minitest::Test
-      parallelize_me!
-
-      include Support::Rescue
-
-      def test_given_names_are_symbols
-        heading = Heading.for(["a", :b])
-
-        assert_equal [:a, :b], heading.given_names
-      end
-
-      def test_no_given_names_without_an_array
-        heading = Heading.for(true)
-
-        assert_nil heading.given_names
-      end
-
-      def test_rejects_nil
-        assert_raises(ArgumentError) { Heading.for(nil) }
-      end
-
-      def test_rejects_repeated_given_names
-        assert_equal "headers must name each column once, not [:a, \"a\"]",
-                     error_from { Heading.for([:a, "a"]) }.message
-      end
-
-      def test_true_takes_the_names_of_the_first_item
-        heading = Heading.for(true)
-
-        assert_predicate heading, :first_item_names?
-      end
-
-      def test_false_takes_the_first_item_as_data
-        heading = Heading.for(false)
-
-        assert_predicate heading, :first_item_data?
-      end
-
-      def test_written_by_default
-        heading = Heading.for(true)
-
-        assert_predicate heading, :written?
-      end
-
-      def test_not_written_without_write_headers
-        heading = Heading.for(true, write_headers: false)
-
-        refute_predicate heading, :written?
-      end
-
-      def test_not_written_without_headers
-        heading = Heading.for(false)
-
-        refute_predicate heading, :written?
-      end
-
-      def test_for_table_is_written
-        heading = Heading.for(false)
-
-        assert_predicate heading.for_table, :written?
-      end
-
-      def test_for_table_is_for_a_table
-        heading = Heading.for(true)
-
-        assert_predicate heading.for_table, :table?
-      end
-    end
-  end
-end
--- a/test/mila/csv/document_test.rb
+++ b/test/mila/csv/document_test.rb
@@ -21,21 +21,22 @@
         assert_equal "a,b\n1,2\n4,3\n", document.to_s
       end
 
-      def test_column_names_names_an_empty_positional_first_item
-        assert_equal "first item [] has no fields to use as columns",
-                     error_from { Document.for([[]]).column_names }.message
-      end
-
       def test_to_s_leaves_a_missing_key_empty
         document = Document.for([{ a: 1, b: 2 }, { b: 3 }])
 
         assert_equal "a,b\n1,2\n,3\n", document.to_s
       end
 
-      def test_to_s_keeps_given_headers_positional
-        document = Document.for([{ a: 1, b: 2 }], headers: [:x, :y])
+      def test_to_s_picks_the_columns_of_given_headers
+        document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: [:b, :a])
+
+        assert_equal "b,a\n2,1\n3,4\n", document.to_s
+      end
 
-        assert_equal "x,y\n1,2\n", document.to_s
+      def test_to_s_leaves_out_the_fields_that_given_headers_do_not_name
+        document = Document.for([{ a: 1, b: 2 }, { a: 3, c: 4 }], headers: [:a])
+
+        assert_equal "a\n1\n3\n", document.to_s
       end
 
       def test_to_s_of_a_lazy_enumerator
@@ -50,12 +51,6 @@
         assert_raises(StopIteration) { Document.for(source).to_s }
       end
 
-      def test_to_s_orders_values_by_the_first_item_under_given_headers
-        document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: [:x, :y])
-
-        assert_equal "x,y\n1,2\n4,3\n", document.to_s
-      end
-
       def test_to_s_orders_values_by_the_first_item_without_headers
         document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: false)
 
@@ -69,27 +64,23 @@
         assert_equal "v\nx\ny\n", document.to_s
       end
 
-      def test_to_s_names_a_first_row_that_cannot_be_headers
-        assert_equal "first item [1, 2] was taken as headers; pass headers: false to write it as data",
-                     error_from { Document.for([[1, 2], [3, 4]]).to_s }.message
+      def test_to_s_writes_rows_as_they_are
+        document = Document.for([[1, 2], [3, 4]])
+
+        assert_equal "1,2\n3,4\n", document.to_s
       end
 
       def test_to_s_names_a_first_item_without_fields
         assert_equal "first item {} has no fields to use as columns", error_from { Document.for([{}]).to_s }.message
       end
 
-      def test_to_s_names_an_empty_first_row
-        assert_equal "first item [] has no fields to use as columns",
+      def test_to_s_names_a_record_after_a_row
+        assert_equal "item {a: 1} is a record, but the first item, [], is a row",
                      error_from { Document.for([[], { a: 1 }]).to_s }.message
       end
 
-      def test_to_s_without_headers_names_an_empty_first_row
-        assert_equal "first item [] has no fields to use as columns",
-                     error_from { Document.for([[]], headers: false).to_s }.message
-      end
-
-      def test_column_names_without_headers_of_positional_rows
-        document = Document.for([[1, 2]], headers: false)
+      def test_column_names_of_rows
+        document = Document.for([[1, 2]])
 
         assert_equal [], document.column_names
       end
@@ -100,20 +91,16 @@
         assert_equal [:x, :y], document.column_names
       end
 
-      def test_column_names_returns_given_headers_over_a_first_row_that_is_not_text
+      def test_column_names_of_rows_under_given_headers
         document = Document.for([[1, 2]], headers: [:a, :b])
 
         assert_equal [:a, :b], document.column_names
       end
 
-      def test_to_s_names_given_headers_of_the_wrong_length
-        assert_equal "headers [:x] do not fit the fields of the first item, {a: 1, b: 2}",
-                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x]).to_s }.message
-      end
+      def test_to_s_leaves_the_column_of_a_given_header_that_names_no_field_blank
+        document = Document.for([{ a: 1, b: 2 }], headers: [:a, :x])
 
-      def test_write_names_given_headers_of_the_wrong_length
-        assert_equal "headers [:x, :y, :z] do not fit the fields of the first item, [1, 2]",
-                     error_from { Document.for([[1, 2]], headers: [:x, :y, :z]).write(StringIO.new) }.message
+        assert_equal "a,x\n1,\n", document.to_s
       end
 
       def test_column_names_names_a_first_item_without_fields
@@ -138,7 +125,7 @@
       end
 
       def test_self_for_rejects_other_headers
-        assert_equal "headers must be true, false or an Array of Strings or Symbols, not nil",
+        assert_equal "headers must be true, false or an Array of names, not nil",
                      error_from { Document.for([], headers: nil) }.message
       end
 
@@ -147,9 +134,9 @@
       end
 
       def test_to_s_with_given_headers
-        document = Document.for(records, headers: [:label, :count])
+        document = Document.for([{ "a" => 1, b: 2 }], headers: ["b", :a])
 
-        assert_equal "label,count\na,1\nb,2\n", document.to_s
+        assert_equal "b,a\n2,1\n", document.to_s
       end
 
       def test_to_s_without_headers
@@ -164,12 +151,6 @@
         assert_equal "name;size\na;1\nb;2\n", document.to_s
       end
 
-      def test_to_s_of_arrays_writes_the_header_row_once
-        document = Document.for([["name", "size"], ["a", 1]])
-
-        assert_equal "name,size\na,1\n", document.to_s
-      end
-
       def test_to_s_of_arrays_without_headers
         document = Document.for([["name", "size"], ["a", 1]], headers: false)
 
@@ -195,15 +176,10 @@
         assert_equal "name,size\na,1\nb,2\n", io.string
       end
 
-      def test_column_names_rejects_given_headers_that_do_not_fit
-        assert_equal "headers [:x, :y, :z] do not fit the fields of the first item, {a: 1, b: 2}",
-                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x, :y, :z]).column_names }.message
-      end
-
       def test_column_names_of_empty_source_with_given_headers
         document = Document.for([], headers: ["a"])
 
-        assert_equal [:a], document.column_names
+        assert_equal ["a"], document.column_names
       end
     end
   end
--- a/test/mila/csv/document_column_test.rb
+++ b/test/mila/csv/document_column_test.rb
@@ -20,90 +20,21 @@
                      error_from { Document.for([{ a: 1, b: 2 }, { b: 3, c: 4 }]).to_s }.message
       end
 
-      def test_to_s_names_a_positional_item_longer_than_the_columns
-        assert_equal "item [1, 2, 3] has more values than the first item has columns",
-                     error_from { Document.for([{ a: 1 }, [1, 2, 3]]).to_s }.message
+      def test_row_after_a_record_raises
+        assert_equal "item [3] is a row, but the first item, {a: 1, b: 2}, is a record",
+                     error_from { Document.for([{ a: 1, b: 2 }, [3]]).to_s }.message
       end
 
-      def test_to_s_leaves_the_missing_values_of_a_short_positional_item_empty
-        document = Document.for([{ a: 1, b: 2 }, [3]])
-
-        assert_equal "a,b\n1,2\n3,\n", document.to_s
-      end
-
-      def test_given_headers_bound_the_width_of_positional_rows
-        assert_equal "item [3, 4, 5] has more values than the first item has columns",
-                     error_from { Document.for([[1, 2], [3, 4, 5]], headers: [:a, :b]).to_s }.message
-      end
-
-      def test_hashes_after_a_header_row_are_written_by_name
-        document = Document.for([%w[id total], { total: 2, id: 1 }])
-
-        assert_equal "id,total\n1,2\n", document.to_s
-      end
-
-      def test_item_with_names_but_no_values_raises_a_csv_error
-        names_only = Object.new.tap { it.define_singleton_method(:keys) { [:a] } }
-
-        assert_kind_of(Error, error_from { Document.for([{ a: 1 }, names_only]).to_s })
-      end
-
-      def test_given_headers_naming_the_fields_in_another_order_pick_them_by_name
-        document = Document.for([{ b: 2, a: 1 }], headers: [:a, :b])
-
-        assert_equal "a,b\n1,2\n", document.to_s
-      end
-
-      def test_given_headers_with_new_names_rename_by_position
-        document = Document.for([{ b: 2, a: 1 }], headers: [:x, :y])
-
-        assert_equal "x,y\n2,1\n", document.to_s
-      end
-
-      def test_given_headers_matching_a_header_row_write_it_once
-        document = Document.for([[:a, :b], [1, 2]], headers: [:a, :b])
-
-        assert_equal "a,b\n1,2\n", document.to_s
+      def test_record_after_a_row_raises
+        assert_equal 'item {total: 2, id: 1} is a record, but the first item, ["id", "total"], is a row',
+                     error_from { Document.for([%w[id total], { total: 2, id: 1 }]).to_s }.message
       end
 
-      def test_given_headers_name_the_columns_of_positional_rows
-        document = Document.for([[1, 2], { b: 4, a: 3 }], headers: [:a, :b])
+      def test_given_headers_are_written_above_rows
+        document = Document.for([[1, 2], [3, 4]], headers: [:a, :b])
 
         assert_equal "a,b\n1,2\n3,4\n", document.to_s
       end
-
-      def test_a_first_row_of_numbers_is_data_under_given_headers
-        document = Document.for([[1, 2], [3, 4]], headers: ["1", "2"])
-
-        assert_equal "1,2\n1,2\n3,4\n", document.to_s
-      end
-
-      def test_given_headers_reordering_a_header_row_reorder_its_columns
-        document = Document.for([[:a, :b], [1, 2]], headers: [:b, :a])
-
-        assert_equal "b,a\n2,1\n", document.to_s
-      end
-
-      def test_given_headers_repeating_a_name_are_misuse
-        assert_raises(ArgumentError) { Document.for([{ a: 1, b: 2 }], headers: [:a, :a]) }
-      end
-
-      def test_header_row_repeating_a_name_raises
-        assert_equal "header row [:a, :a] names :a more than once",
-                     error_from { Document.for([[:a, :a], [1, 2]]).to_s }.message
-      end
-
-      def test_first_row_repeating_a_value_is_data_without_headers
-        document = Document.for([[:a, :a], [1, 2]], headers: false)
-
-        assert_equal "a,a\n1,2\n", document.to_s
-      end
-
-      def test_text_first_row_renamed_by_given_headers_is_data
-        document = Document.for([["alice", "smith"], ["bob", "jones"]], headers: [:first, :last])
-
-        assert_equal "first,last\nalice,smith\nbob,jones\n", document.to_s
-      end
     end
   end
 end
--- a/test/mila/csv/document_option_test.rb
+++ b/test/mila/csv/document_option_test.rb
@@ -15,9 +15,10 @@
         assert_kind_of(ArgumentError, error_from { subject.with(headers: nil) })
       end
 
-      def test_self_for_rejects_headers_that_are_not_names
-        assert_equal "headers must be true, false or an Array of Strings or Symbols, not [1]",
-                     error_from { Document.for([{ a: 1 }], headers: [1]) }.message
+      def test_given_headers_can_be_anything_that_names_a_column
+        document = Document.for([[1, 2]], headers: [2026, 2027])
+
+        assert_equal "2026,2027\n1,2\n", document.to_s
       end
 
       def test_to_s_passes_csv_options_through
@@ -26,11 +27,16 @@
         assert_equal "\"a\"\n\"1\"\n", document.to_s
       end
 
-      def test_to_s_of_a_csv_row_with_a_blank_header_raises_a_csv_error
+      def test_to_s_of_a_csv_row_with_a_blank_header_keeps_its_field
         rows = ::CSV.parse("a,\n1,2\n", headers: true).each.to_a
 
-        assert_equal %(item #{rows.first.inspect} has field names that are not text: [nil]),
-                     error_from { Document.for(rows).to_s }.message
+        assert_equal "a,\"\"\n1,2\n", Document.for(rows).to_s
+      end
+
+      def test_csv_table_writes_its_rows
+        table = ::CSV.parse("id,total\n1,2\n", headers: true)
+
+        assert_equal "id,total\n1,2\n", Document.for(table).to_s
       end
 
       def test_to_s_of_an_empty_source_writes_the_given_headers
@@ -39,28 +45,12 @@
         assert_equal "a,b\n", document.to_s
       end
 
-      def test_self_for_rejects_empty_headers
-        assert_raises(ArgumentError) { Document.for([{ a: 1 }], headers: []) }
-      end
-
       def test_write_headers_false_leaves_out_the_header_row
         document = Document.for([{ a: 1 }], write_headers: false)
 
         assert_equal "1\n", document.to_s
       end
 
-      def test_given_headers_that_do_not_fit_raise_without_a_header_row
-        assert_equal "headers [:x] do not fit the fields of the first item, {a: 1, b: 2}",
-                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x], write_headers: false).to_s }.message
-      end
-
-      def test_given_headers_that_do_not_fit_positional_rows_raise_before_writing
-        io = StringIO.new
-        error_from { Document.for([[1, 2, 3], [4, 5, 6]], headers: [:a, :b], write_headers: false).write(io) }
-
-        assert_equal "", io.string
-      end
-
       def accented
         0xE9.chr(Encoding::UTF_8)
       end
@@ -105,27 +95,6 @@
 
         assert_equal "id,total\n1,2\n", document.to_s
       end
-
-      def test_empty_csv_table_keeps_its_headers
-        table = ::CSV.parse("id,total\n", headers: true)
-        document = Document.for(table)
-
-        assert_equal "id,total\n", document.to_s
-      end
-
-      def test_header_row_of_a_csv_table_is_written_once
-        table = ::CSV.parse("id,total\n1,2\n", headers: true, return_headers: true)
-        document = Document.for(table)
-
-        assert_equal "id,total\n1,2\n", document.to_s
-      end
-
-      def test_csv_table_in_column_mode_writes_its_rows
-        table = ::CSV.parse("id,total\n1,2\n", headers: true)
-        document = Document.for(table.by_col)
-
-        assert_equal "id,total\n1,2\n", document.to_s
-      end
 
       def test_write_rejects_a_class
         assert_raises(ArgumentError) { Document.for([1]).write(::File) }
--- a/test/mila/csv/document_table_test.rb
+++ b/test/mila/csv/document_table_test.rb
@@ -21,9 +21,10 @@
         assert_equal [:a], document.to_table.headers
       end
 
-      def test_to_table_without_headers_names_positional_items
-        assert_equal 'first item ["a", "b"] has no names to use as table headers; pass headers: true or an Array',
-                     error_from { Document.for([%w[a b], %w[c d]], headers: false).to_table }.message
+      def test_to_table_without_headers_takes_the_first_row_as_headers
+        table = Document.for([%w[a b], %w[c d]], headers: false).to_table
+
+        assert_equal %w[a b], table.headers
       end
 
       def test_to_table_without_headers_keeps_every_item
@@ -57,14 +58,16 @@
         assert_equal records, rows
       end
 
-      def test_to_table_names_given_headers_that_do_not_fit
-        assert_equal "headers [:a] do not fit the fields of the first item, {a: 1, b: 2}",
-                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:a]).to_table }.message
+      def test_to_table_picks_the_columns_of_given_headers
+        table = Document.for([{ a: 1, b: 2 }], headers: [:b]).to_table
+
+        assert_equal [[:b], [2]], table.to_a
       end
 
-      def test_to_table_names_a_first_row_taken_as_headers_that_is_not_text
-        assert_equal "first item [1, 2] was taken as headers; pass headers: false to write it as data",
-                     error_from { Document.for([[1, 2], [3, 4]]).to_table }.message
+      def test_to_table_takes_the_first_row_as_headers
+        table = Document.for([[1, 2], [3, 4]]).to_table
+
+        assert_equal [[1, 2], [3, 4]], table.to_a
       end
 
       def test_to_table_of_an_empty_source_with_given_headers
--- a/test/mila/csv/document_value_test.rb
+++ b/test/mila/csv/document_value_test.rb
@@ -56,14 +56,14 @@
                      error_from { [{ a: 1 }, nil].to_csv }.message
       end
 
-      def test_values_reject_given_headers
-        assert_equal "headers name columns, but the first item, 1, is a value",
-                     error_from { [1, 2].to_csv(headers: [:a, :b]) }.message
+      def test_given_headers_are_written_above_the_values
+        assert_equal "a,b\n1,2\n", [1, 2].to_csv(headers: [:a, :b])
       end
 
-      def test_values_have_no_table
-        assert_equal "the first item, 1, is a value, so there are no columns to make a table from",
-                     error_from { [1, 2].to_csv_table }.message
+      def test_values_are_the_headers_of_a_table
+        table = [1, 2].to_csv_table
+
+        assert_equal [1, 2], table.headers
       end
 
       def test_values_have_no_column_names
```

---

### Patch 3: `03-one-output-module.patch` — one `OutputMethods` module; delete `CollectionMethods` and `RecordMethods`

```diff
--- a/lib/mila/csv/output_methods.rb
+++ b/lib/mila/csv/output_methods.rb
@@ -3,16 +3,31 @@
 module Mila
   module CSV
     # OutputMethods are the methods that `using Mila::Refinements::CSV` and `require "mila/core_extension/csv"` add
-    # to collections, hashes, structs and data objects. They write the document that `to_csv_document` returns, which
-    # comes from CollectionMethods or RecordMethods.
+    # to collections, hashes, structs and data objects. A collection writes each item as a row; a hash, a struct
+    # or a data object writes itself as one.
     #
     # ```
     # using Mila::Refinements::CSV
     #
     # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
+    # { id: 1, total: 20 }.to_csv                         # => "id,total\n1,20\n"
     # ```
     #
     module OutputMethods
+      # Returns the Document for the collection or record, which can be written more than one way. Each write
+      # reads the collection again.
+      #
+      # ```
+      # document = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_document
+      #
+      # document.to_s             # => "id,total\n1,20\n2,35\n"
+      # document.column_names     # => [:id, :total]
+      # document.to_table[:total] # => [20, 35]
+      # ```
+      def to_csv_document(**)
+        Document.for(self, **)
+      end
+
       # Writes the collection to `io` as CSV and returns `io`, taking the same options as #to_csv.
       #
       # ```
@@ -22,29 +37,33 @@
       # orders.write_csv(io)
       # io.string # => "id,total\n1,20\n2,35\n"
       #
-      # File.open("orders.csv", "w") { orders.write_csv(it, headers: [:order, :amount]) }
+      # File.open("orders.csv", "w") { orders.write_csv(it, headers: [:total]) }
       # ```
       def write_csv(io, **)
         to_csv_document(**).write(io)
       end
 
-      # Returns the collection as a CSV string.
+      # Returns the collection as a CSV string. The first item decides the columns, and `headers` picks them.
       #
       # ```
       # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
       #
-      # orders.to_csv                             # => "id,total\n1,20\n2,35\n"
-      # orders.to_csv(headers: false)             # => "1,20\n2,35\n"
-      # orders.to_csv(headers: [:order, :amount]) # => "order,amount\n1,20\n2,35\n"
-      # orders.to_csv(col_sep: ";")               # => "id;total\n1;20\n2;35\n"
-      #
-      # [[:id, :total], [1, 20], [2, 35]].to_csv  # => "id,total\n1,20\n2,35\n"
-      # [[1, 20], [2, 35]].to_csv(headers: false) # => "1,20\n2,35\n"
-      # Set[1, 20].to_csv                         # => "1,20\n"
-      # [nil, { id: 1 }].to_csv
-      # # => raises Mila::CSV::Error, "item {id: 1} is a record, but the first item, nil, is a value"
-      # [[1, 20], [2, 35]].to_csv
-      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
+      # orders.to_csv                        # => "id,total\n1,20\n2,35\n"
+      # orders.to_csv(headers: false)        # => "1,20\n2,35\n"
+      # orders.to_csv(headers: [:total])     # => "total\n20\n35\n"
+      # orders.to_csv(headers: [:total, :id]) # => "total,id\n20,1\n35,2\n"
+      # orders.to_csv(col_sep: ";")          # => "id;total\n1;20\n2;35\n"
+      #
+      # { id: 1, buyer: { name: "Ada" } }.to_csv # => "id,buyer.name\n1,Ada\n"
+      # { id: 1, tags: ["new", "paid"] }.to_csv  # => "id,tags\n1,\"[\"\"new\"\",\"\"paid\"\"]\"\n"
+      #
+      # [[1, 20], [2, 35]].to_csv                        # => "1,20\n2,35\n"
+      # [[1, 20], [2, 35]].to_csv(headers: [:id, :total]) # => "id,total\n1,20\n2,35\n"
+      # [1, 20].to_csv                                   # => "1,20\n"
+      #
+      # [{ id: 1 }, { id: 2, total: 35 }].to_csv
+      # # => raises Mila::CSV::Error,
+      # #    "item {id: 2, total: 35} has fields [:total] that the first item has no column for"
       #
       # Point = Struct.new(:x, :y)
       #
--- a/lib/mila/csv/collection_methods.rb
+++ /dev/null
@@ -1,28 +0,0 @@
-module Mila
-  module CSV
-    # CollectionMethods make each item of a collection one CSV record, for `using Mila::Refinements::CSV` and
-    # `require "mila/core_extension/csv"`, on top of OutputMethods.
-    #
-    # ```
-    # using Mila::Refinements::CSV
-    #
-    # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
-    # ```
-    #
-    module CollectionMethods
-      # Returns the Document for the collection, which can be written more than one way. Each write reads the
-      # collection again.
-      #
-      # ```
-      # document = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_document
-      #
-      # document.to_s             # => "id,total\n1,20\n2,35\n"
-      # document.column_names     # => [:id, :total]
-      # document.to_table[:total] # => [20, 35]
-      # ```
-      def to_csv_document(**)
-        Document.for(self, **)
-      end
-    end
-  end
-end
--- a/lib/mila/csv/record_methods.rb
+++ /dev/null
@@ -1,34 +0,0 @@
-module Mila
-  module CSV
-    # RecordMethods make a hash, a struct or a data object one CSV record, for `using Mila::Refinements::CSV` and
-    # `require "mila/core_extension/csv"`, on top of OutputMethods.
-    #
-    # ```
-    # using Mila::Refinements::CSV
-    #
-    # { id: 1, total: 20 }.to_csv # => "id,total\n1,20\n"
-    # ```
-    #
-    module RecordMethods
-      # Returns the Document for the object as its one record, so every CSV method of OutputMethods writes
-      # it as one row.
-      #
-      # ```
-      # Point = Struct.new(:x, :y)
-      # Size = Data.define(:width)
-      #
-      # { id: 1, total: 20 }.to_csv_document.to_s   # => "id,total\n1,20\n"
-      # { id: 1, total: 20 }.to_csv(headers: false) # => "1,20\n"
-      # { id: 1, total: 20 }.to_tsv                 # => "id\ttotal\n1\t20\n"
-      # { id: 1 }.to_csv_table.to_a                 # => [[:id], [1]]
-      # Point.new(1, 2).to_csv                      # => "x,y\n1,2\n"
-      # Size.new(width: 3).to_csv                   # => "width\n3\n"
-      # {}.to_csv
-      # # => raises Mila::CSV::Error, "first item {} has no fields to use as columns"
-      # ```
-      def to_csv_document(**)
-        Document.for([self], **)
-      end
-    end
-  end
-end
--- a/lib/mila/core_extension/csv.rb
+++ b/lib/mila/core_extension/csv.rb
@@ -6,7 +6,7 @@
 # require "mila/core_extension/csv"
 #
 # [{ id: 1, total: 20 }].to_csv   # => "id,total\n1,20\n"
-# [[:id, :total], [1, 20]].to_csv # => "id,total\n1,20\n"
+# [[1, 20], [2, 35]].to_csv       # => "1,20\n2,35\n"
 # "id\n1\n".each_csv_record.to_a  # => [{id: "1"}]
 # ```
 #
@@ -17,7 +17,6 @@
 require "stringio"
 require_relative "../../mila"
 
-[Enumerable, Array].each { it.prepend Mila::CSV::CollectionMethods, Mila::CSV::OutputMethods }
-[Hash, Struct, Data].each { it.prepend Mila::CSV::RecordMethods, Mila::CSV::OutputMethods }
+[Enumerable, Array, Data].each { it.prepend Mila::CSV::OutputMethods }
 [String, IO, StringIO, Pathname].each { it.prepend Mila::CSV::InputMethods }
 CSV::Row.prepend Mila::CSV::RowMethods
--- a/lib/mila/refinements/csv.rb
+++ b/lib/mila/refinements/csv.rb
@@ -16,11 +16,9 @@
     #
     # See Mila::CSV.
     module CSV
-      refine(::Enumerable) { import_methods Mila::CSV::OutputMethods, Mila::CSV::CollectionMethods }
-      refine(::Array) { import_methods Mila::CSV::OutputMethods, Mila::CSV::CollectionMethods }
-      refine(::Hash) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
-      refine(::Struct) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
-      refine(::Data) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
+      refine(::Enumerable) { import_methods Mila::CSV::OutputMethods }
+      refine(::Array) { import_methods Mila::CSV::OutputMethods }
+      refine(::Data) { import_methods Mila::CSV::OutputMethods }
       refine(::String) { import_methods Mila::CSV::InputMethods }
       refine(::IO) { import_methods Mila::CSV::InputMethods }
       refine(::StringIO) { import_methods Mila::CSV::InputMethods }
--- a/sig/lib/mila/csv/output_methods.rbs
+++ b/sig/lib/mila/csv/output_methods.rbs
@@ -1,6 +1,8 @@
 module Mila
   module CSV
     module OutputMethods
+      def to_csv_document: (**untyped options) -> Document
+
       def write_csv: [T < io] (T io, **untyped options) -> T
 
       def to_csv: (**untyped options) -> String
--- a/sig/lib/mila/csv/collection_methods.rbs
+++ /dev/null
@@ -1,7 +0,0 @@
-module Mila
-  module CSV
-    module CollectionMethods
-      def to_csv_document: (**untyped options) -> Document
-    end
-  end
-end
--- a/sig/lib/mila/csv/record_methods.rbs
+++ /dev/null
@@ -1,7 +0,0 @@
-module Mila
-  module CSV
-    module RecordMethods
-      def to_csv_document: (**untyped options) -> Document
-    end
-  end
-end
--- a/test/mila/csv/output_methods_test.rb
+++ b/test/mila/csv/output_methods_test.rb
@@ -10,7 +10,6 @@
       class Shelf
         include ::Enumerable
         include OutputMethods
-        include CollectionMethods
 
         def each(&)
           [{ name: "a", size: 1 }].each(&)
```

---

### Patch 4: `04-readme.patch` — README example

```diff
--- a/README.md
+++ b/README.md
@@ -34,7 +34,7 @@
 
 orders.to_csv                             # => "id,total\n1,20\n2,35\n"
 orders.to_tsv(headers: false)             # => "1\t20\n2\t35\n"
-orders.to_csv(headers: [:order, :amount]) # => "order,amount\n1,20\n2,35\n"
+orders.to_csv(headers: [:total])          # => "total\n20\n35\n"
 orders.to_csv_table.headers               # => [:id, :total]
 orders.write_csv($stdout)
 
```

---

### Execution

```bash
cd /workspace/mila_wts/csv-ergonomics   # or any checkout of master
git apply .patches/*.patch
bundle exec rake
```
