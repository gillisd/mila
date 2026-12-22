# CSV That Just Works Implementation Plan

> **Status (2026-12-14):** executed, then revised after review and by David. Where this plan and the code differ, the code wins:
> - Reading uses Ruby's `CSV` directly (`CSV.new`, `CSV.foreach`) through `Mila::CSV::InputMethods`. The `Input` and `LineStream` classes, and Review Focus item 1 (records from a pipe that is still open), were dropped.
> - The refinement is `Mila::Refinements::CSV`, and `require "mila/core_extension/csv"` patches the core classes. `Mila::CSV.extend_core!` and `Mila::CSV::Refinements` are gone.
> - `HashMethods` became `RecordMethods`, covering Hash, Struct and Data. `Record`, `Layout` and `RowSequence` are private.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make `to_csv` as effortless as `to_json` on any hash or collection, and let CSV stream in and out of any IO lazily, so a pipeline processes CSV the way mlr or gawk does.

**Architecture:** Writing stays in `Mila::CSV::Document`, which takes every collection, hash and nested value. A new `Mila::CSV::Input` reads records one line at a time and returns them as a lazy enumerator. One refinement, `using Mila::CSV::Refinements`, and `Mila::CSV.extend_core!` add the methods to `Enumerable`, `Array`, `Hash`, `IO`, `StringIO`, `String` and `Pathname`.

**Tech Stack:** Ruby 4.0, the csv gem (~> 3.3), Minitest 6, Zeitwerk, RBS, RuboCop with the house config.

**Spec:** David's statement of the objective, verbatim:
> the objective of mila's csv is to give similar ergonomics as the excellent to_json method that just.works. on basically every ruby hash. it should also have first class streaming support, so that one can process csvs just like mlr or gawk can. it should be very ergonomic as well

Earlier decisions from the same conversation: `write_csv` takes an IO and nothing else, so a CLI can stream to `$stdout`. enum_csv's block form is not adopted, because `lazy.map` covers it.

## Global Constraints

- Worktree `/workspace/mila_wts/csv-ergonomics`, branch `csv-ergonomics` (stacked on `core-methods`, PR #4). Commit after every task and push.
- `/workspace/mila_wts/mila/CLAUDE.md` rules:
  - Naming comes first.
  - No class names ending in -er/-or, and no plural class names.
  - At most one positional argument (splats like `system *cmd` are allowed where idiomatic).
  - Prefer delegation to threading arguments through methods.
  - No comments in tests, and one assertion per test.
  - No leaky abstractions.
  - No rewriting history.
- Test snippets in this plan use one-line `def x = ...` methods to keep the plan short. Write them as ordinary `def ... end` methods, as every existing test does.
- Every new test class starts with `parallelize_me!`. The exception is a class that inspects process-wide state; that one stays serial.
- Docs are Active Support style: mostly `# =>` examples and little prose, with no per-parameter docs.
- RBS in `sig/` covers public methods only, never private ones. `bundle exec rake` must pass: tests, rubocop, `rbs:validate` and `rbs:library`.
- Mila has no users, so rename and remove freely, with no compatibility shims.
- Paths use `Pathname`, never `File.join` or string paths.
- Bad data raises `Mila::CSV::Error`; misuse of the API (a bad option or a wrong type) raises `ArgumentError`.
- `write_csv(io)` takes an IO and nothing else.

## Review Focus

1. **Live pipe input:** a producer that has written two lines but not closed the pipe (`tail -f`, a slow command). The first record must arrive at once; stdlib `CSV` lags one line and blocks on `row_sep: :auto`. Test in Task 6.
2. **CRLF input:** Excel and Windows files. No `"\r"` may end up in keys or values. Test in Task 6.
3. **A UTF-8 byte order mark** at the start of the input. The first key must be `:id`, not `:"﻿id"`. Test in Task 6.
4. **A quoted field that spans lines.** It must come back as one record with the newline inside the value. Test in Task 6.
5. **Partly reading a file through `Pathname#each_csv_record`** (`first(1)`). The file must be closed afterwards. Serial test in Task 6.

---

### Task 1: Rename `header_values` to `column_names`

**Files:**
- Modify: `lib/mila/csv/record.rb`, `lib/mila/csv/document.rb`, `lib/mila/csv/enumerable_methods.rb` (doc examples), `sig/lib/mila/csv/record.rbs`, `sig/lib/mila/csv/document.rbs`
- Test: `test/mila/csv/record_test.rb`, `test/mila/csv/document_test.rb`, and every test that calls `header_values`

**Interfaces:**
- Produces: `Record#column_names -> Array[Symbol]` and `Document#column_names -> Array[Symbol]`, which replace `header_values`. Private helpers named after header values are renamed to match, e.g. `given_header_values` becomes `given_column_names`.

- [ ] **Step 1:** Rename the tests first: `grep -rln header_values test | xargs sed -i 's/header_values/column_names/g'`. Run `bundle exec rake test` and expect a NoMethodError for `column_names`.
- [ ] **Step 2:** Rename the code, docs and signatures in the listed files.
- [ ] **Step 3:** Confirm `grep -rn header_value lib sig test README.md` prints nothing. Run `bundle exec rake` and expect it to pass.
- [ ] **Step 4:** Commit: "Call the field names of a CSV record and document column_names".

### Task 2: Collections of values write one line, and mixed collections raise

**Files:**
- Modify: `lib/mila/csv/document.rb`, `lib/mila/csv/enumerable_methods.rb`, `lib/mila/csv/refinements.rb`, `lib/mila/csv.rb`
- Delete: `lib/mila/csv/array_methods.rb`, `sig/lib/mila/csv/array_methods.rbs`
- Test: `test/mila/csv/document_value_test.rb` (new, class `DocumentValueTest`); update `test/mila/csv/core_extension_test.rb`, which refers to `ArrayMethods`

**Interfaces:**
- Produces:
  - `Document` writes one line when the first item is not structured (`!Record.new(first).structured?`). Every option still passes through to `::CSV`.
  - `EnumerableMethods` alone serves `Array` and every other collection.
  - The refinement and `extend_core!` apply `EnumerableMethods` to `::Array`. Array needs it applied directly because the csv gem defines `Array#to_csv` on `Array` itself.

- [ ] **Step 1: Write the failing tests** in `DocumentValueTest` (with `using Refinements`). One assertion each:

```ruby
def test_set_of_values_writes_one_line = assert_equal("1,2\n", Set[1, 2].to_csv)
def test_range_writes_one_line = assert_equal("1,2,3\n", (1..3).to_csv)
def test_values_take_options = assert_equal("1;2\n", Set[1, 2].to_csv(col_sep: ";"))
def test_values_write_tsv = assert_equal("1\t2\n", Set[1, 2].to_tsv)
def test_lazy_values_write_one_line = assert_equal("1,2\n", [1, 2].lazy.to_csv)
def test_nil_values_write_empty_fields = assert_equal(",\n", [nil, nil].to_csv)

def test_record_after_a_value_raises
  assert_equal "item {a: 1} is a record, but the first item, nil, is a value",
               error_from { [nil, { a: 1 }].to_csv }.message
end

def test_value_after_a_record_raises
  assert_equal "item nil is a value, but the first item, {a: 1}, is a record",
               error_from { [{ a: 1 }, nil].to_csv }.message
end

def test_values_reject_given_headers
  assert_equal "headers name columns, but the first item, 1, is a value",
               error_from { [1, 2].to_csv(headers: [:a, :b]) }.message
end

def test_values_have_no_table
  assert_equal "the first item, 1, is a value, so there are no columns to make a table from",
               error_from { [1, 2].to_csv_table }.message
end
```

All four raise `Mila::CSV::Error`; `error_from` comes from `Support::Rescue`.

- [ ] **Step 2:** Run `bundle exec ruby -Itest test/mila/csv/document_value_test.rb`. Expect failures: `Set`/`Range` raise "cannot write 1", and `[nil, { a: 1 }]` returns `",{a: 1}\n"`.
- [ ] **Step 3:** In `Document`, decide by the first item: a value means one line, a record means a table. Raise the messages above when a later item doesn't fit, while streaming, without reading ahead. `write(io)` streams the line the same way. Delete `ArrayMethods`, refine `::Array` with `EnumerableMethods`, and have `extend_core!` prepend `EnumerableMethods` to `::Array`.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. The existing tests for `[1, 20].to_csv` and `[].to_csv` must still pass.
- [ ] **Step 5:** Commit: "Write any collection of values as one CSV line and raise on records mixed with values".

### Task 3: A hash is one record

Already done in c879a1c: `using Mila::CSV::Refinements` is the refinement itself, and `require "mila/core_ext/csv"` patches everywhere (the loader ignores `lib/mila/core_ext`). This task adds `Hash` to both.

**Files:**
- Create: `lib/mila/csv/hash_methods.rb`, `sig/lib/mila/csv/hash_methods.rbs`
- Modify: `lib/mila/csv/refinements.rb` (adds `refine ::Hash`), `lib/mila/csv.rb` (`extend_core!`)
- Test: `test/mila/csv/hash_test.rb` (new, class `HashTest`), `test/mila/csv/core_extension_test.rb`

**Interfaces:**
- Consumes: Task 2's `EnumerableMethods`.
- Produces:
  - `Mila::CSV::HashMethods#to_csv_document(headers: true, **options) -> Document`, which is `Document.for([self], ...)`. Since every other method goes through `to_csv_document`, `to_csv`, `to_tsv`, `write_csv` and `to_csv_table` on a hash all treat it as one record.
  - `extend_core!` also prepends `HashMethods` to `::Hash`.

- [ ] **Step 1: Write the failing tests** in `HashTest` (`using Refinements`):

```ruby
def test_to_csv = assert_equal("id,total\n1,20\n", { id: 1, total: 20 }.to_csv)
def test_to_csv_without_headers = assert_equal("1,20\n", { id: 1, total: 20 }.to_csv(headers: false))
def test_to_tsv = assert_equal("id\ttotal\n1\t20\n", { id: 1, total: 20 }.to_tsv)
def test_to_csv_table = assert_equal([[:id], [1]], { id: 1 }.to_csv_table.to_a)

def test_write_csv
  io = StringIO.new
  { id: 1 }.write_csv(io)

  assert_equal "id\n1\n", io.string
end

def test_empty_hash_raises = assert_equal("first item {} has no fields to use as columns", error_from { {}.to_csv }.message)
```

In `CoreExtensionTest`:

```ruby
def test_patches_hash
  assert_equal "id\n1\n", run_ruby("Mila::CSV.extend_core!; print({ id: 1 }.to_csv)")
end
```

- [ ] **Step 2:** Run the two files. Expect the hash tests to fail with "first item [:id, 1] was taken as headers".
- [ ] **Step 3:** Implement `HashMethods`. Add `refine ::Hash` to `Refinements`, with `EnumerableMethods` then `HashMethods`, so `HashMethods` wins. Extend `extend_core!` and add the RBS.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass.
- [ ] **Step 5:** Commit: "Write a hash as one CSV record".

**Ruling:** `{}.to_csv` raises like `[{}].to_csv`, because a hash is exactly a one-item collection. If wrong, it costs one special case returning `""`.

### Task 4: `to_tsv` takes every CSV option

**Files:**
- Modify: `lib/mila/csv/enumerable_methods.rb`, `sig/lib/mila/csv/enumerable_methods.rbs`
- Test: `test/mila/csv/enumerable_methods_test.rb`

**Interfaces:**
- Produces: `to_tsv(headers: true, **options) -> String`. Passing `col_sep:` raises `ArgumentError`.
- `to_csv_table` stays `headers:`-only, since a `CSV::Table` has no text format for options to shape. That is a ruling, documented in its doc comment.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_to_tsv_takes_options
  assert_equal "'a'\n'1'\n", [{ a: 1 }].to_tsv(quote_char: "'", force_quotes: true)
end

def test_to_tsv_rejects_col_sep
  assert_equal "to_tsv separates columns with tabs; call to_csv(col_sep: \",\") instead",
               error_from { [{ a: 1 }].to_tsv(col_sep: ",") }.message
end
```

- [ ] **Step 2:** Run them. Expect `unknown keyword: :quote_char`.
- [ ] **Step 3:** Implement. The message interpolates the given `col_sep` with `inspect`.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Pass every CSV option through to_tsv".

### Task 5: Nested values flatten into columns, as mlr does

**Files:**
- Modify: `lib/mila/csv/record.rb`, `sig/lib/mila/csv/record.rbs` (only if public signatures change)
- Test: `test/mila/csv/record_nesting_test.rb` (new, class `RecordNestingTest`)

**Interfaces:**
- Produces: `Record#column_names` and `Record#values` flatten nested values:
  - **A non-empty Hash value** becomes one column per leaf, named by joining the keys with `"."`, e.g. `:"buyer.name"`.
  - **An Array value** becomes its JSON text, so the column count never depends on its length.
  - **An empty Hash value** becomes the cell `{}`.
  - Every other value (Struct, Time, …) is written as is.
  - `values_at` and the shape checks in `Document` use the flattened names unchanged.

- [ ] **Step 1: Write the failing tests** (`using Refinements`):

```ruby
def test_nested_hash = assert_equal("id,buyer.name\n1,a\n", { id: 1, buyer: { name: "a" } }.to_csv)
def test_deeply_nested_hash = assert_equal("a.b.c\n1\n", { a: { b: { c: 1 } } }.to_csv)
def test_array_value = assert_equal("id,tags\n1,\"[\"\"x\"\",\"\"y\"\"]\"\n", { id: 1, tags: ["x", "y"] }.to_csv)
def test_empty_hash_value = assert_equal("id,a\n1,{}\n", { id: 1, a: {} }.to_csv)
def test_nested_column_names = assert_equal([:id, :"buyer.name"], Record.new({ id: 1, buyer: { name: "a" } }).column_names)

def test_nested_field_missing_from_the_first_item_raises
  records = [{ buyer: { name: "a" } }, { buyer: { name: "b", city: "c" } }]

  assert_equal "item {buyer: {name: \"b\", city: \"c\"}} has fields [:\"buyer.city\"] that the first item has no column for",
               error_from { records.to_csv }.message
end
```

- [ ] **Step 2:** Run them. Expect cells such as `{name: "a"}`.
- [ ] **Step 3:** Flatten in `Record`, keeping its methods within the house metrics. Use `JSON.generate` for arrays (`require "json"` at the top of `record.rb`).
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Flatten nested hashes into dotted CSV columns and write arrays as JSON".

**Ruling:** arrays become JSON text rather than mlr's `tags.1`, `tags.2` columns, because indexed columns change with each row's array length and would break the shape check. If wrong, it costs adding indexed flattening behind an option.

### Task 6: Stream records in from any IO, string or file

**Files:**
- Create:
  - `lib/mila/csv/input.rb`
  - `lib/mila/csv/io_methods.rb` (also refined into `StringIO`)
  - `lib/mila/csv/string_methods.rb`
  - `lib/mila/csv/pathname_methods.rb`
  - one signature per new file under `sig/lib/mila/csv/`
- Modify: `lib/mila/csv/refinements.rb`, `lib/mila/csv.rb` (`extend_core!`)
- Test:
  - `test/mila/csv/input_test.rb` (`InputTest`)
  - `test/mila/csv/input_stream_test.rb` (`InputStreamTest`)
  - `test/mila/csv/input_file_test.rb` (`InputFileTest`, serial, with no `parallelize_me!`)
  - `test/mila/csv/core_extension_test.rb`

**Interfaces:**
- Produces:
  - **`Mila::CSV::Input.for(io, headers: true, **options) -> Input`.** It is a `Data` with `io`, `headers` and `options`, and validates them like `Document` does: `headers` must be `true`, `false` or an Array of Strings or Symbols.
  - **`Input#each_record`.** With a block, it yields each record and returns the Input; without one, it returns an `Enumerator::Lazy`. A record is:
    - `Hash[Symbol, String?]` keyed by the header line's names, with `to_sym` applied exactly, when `headers: true`;
    - keyed by the given names when `headers` is an Array, in which case the first line is data;
    - `Array[String?]` when `headers: false`.
  - **`each_csv_record(headers: true, **options, &)` and `each_tsv_record(headers: true, **options, &)`** on `IO`, `StringIO`, `String` and `Pathname`.
    - Both return what `Input#each_record` returns.
    - `each_tsv_record` raises `ArgumentError` on `col_sep:`.
    - `Pathname` opens the file inside the enumerator, with `open` and a block, so it opens only when iterated and closes when iteration stops.
    - `String` reads through `StringIO`.
- Algorithm, which the signature does not determine: read one line at a time with `io.gets`. While the gathered text has an odd number of `quote_char` characters (default `"`), append the next line. Then parse the text with `::CSV.parse_line(text, **options)`.
  - Do not use `::CSV.new(io)`. It checks `eof?` after each chunk, which waits for the next byte, and `row_sep: :auto` reads 1 KiB ahead. Both stall live pipes.
  - `parse_line` handles `\r\n` per line.
  - Skip lines that are empty after removing `\r\n`.
  - Strip a leading `"﻿"` from the first line.
  - **Duplicate names in the header line** raise `Mila::CSV::Error`, e.g. `header names :a twice`.
  - **A row with more fields than names** raises `Mila::CSV::Error`, e.g. `line 2 has 3 fields but the header names 2 columns`. A row with fewer fields maps the missing names to `nil`.
  - Options other than `headers` and `quote_char` pass to `parse_line` (e.g. `col_sep`, `converters: :numeric`).

- [ ] **Step 1: Write the failing tests.** In `InputTest`, `using Refinements`:

```ruby
def test_reads_records = assert_equal([{ id: "1", total: "20" }], "id,total\n1,20\n".each_csv_record.to_a)
def test_returns_lazy = assert_kind_of(Enumerator::Lazy, "id\n1\n".each_csv_record)
def test_without_headers = assert_equal([["id"], ["1"]], "id\n1\n".each_csv_record(headers: false).to_a)
def test_given_headers = assert_equal([{ a: "1" }], "1\n".each_csv_record(headers: [:a]).to_a)
def test_tsv = assert_equal([{ a: "1", b: "2" }], "a\tb\n1\t2\n".each_tsv_record.to_a)
def test_converters = assert_equal([{ a: 1 }], "a\n1\n".each_csv_record(converters: :numeric).to_a)
def test_short_row_fills_nil = assert_equal([{ a: "1", b: nil }], "a,b\n1\n".each_csv_record.to_a)
def test_blank_lines_skipped = assert_equal([{ a: "1" }], "a\n\n1\n".each_csv_record.to_a)
def test_empty_input = assert_equal([], "".each_csv_record.to_a)
def test_header_names_kept_exactly = assert_equal([{ "Order ID": "1" }], "Order ID\n1\n".each_csv_record.to_a)
def test_crlf = assert_equal([{ id: "1", total: "20" }], "id,total\r\n1,20\r\n".each_csv_record.to_a)
def test_bom = assert_equal([{ id: "1" }], "﻿id\n1\n".each_csv_record.to_a)
def test_multiline_field = assert_equal([{ a: "x\ny", b: "2" }], "a,b\n\"x\ny\",2\n".each_csv_record.to_a)
def test_stringio = assert_equal([{ a: "1" }], StringIO.new("a\n1\n").each_csv_record.to_a)
def test_long_row_raises = assert_equal("line 2 has 3 fields but the header names 2 columns", error_from { "a,b\n1,2,3\n".each_csv_record.to_a }.message)
def test_duplicate_header_raises = assert_equal("header names :a twice", error_from { "a,a\n1,2\n".each_csv_record.to_a }.message)
def test_tsv_rejects_col_sep = assert_raises(ArgumentError) { "a\n".each_tsv_record(col_sep: ",") }
```

In `InputStreamTest`:

```ruby
def test_live_pipe_yields_before_the_writer_closes
  reader, writer = IO.pipe
  writer.write("id,total\n1,20\n")

  assert_equal [{ id: "1", total: "20" }], Timeout.timeout(2) { reader.each_csv_record.first(1) }
ensure
  writer&.close
end
```

In the serial `InputFileTest` (Linux `/proc` counts this process's open files; the class must not run alongside parallel tests):

```ruby
def test_partial_read_closes_the_file
  path = Pathname(Dir.mktmpdir) / "orders.csv"
  path.write("id\n1\n2\n")
  open_files = -> { Pathname("/proc/self/fd").children.size }
  before = open_files.call
  path.each_csv_record.first(1)

  assert_equal before, open_files.call
end
```

`CoreExtensionTest`:

```ruby
def test_patches_io = assert_equal("1", run_ruby('Mila::CSV.extend_core!; print StringIO.new("a\n1\n").each_csv_record.first[:a]'))
```

- [ ] **Step 2:** Run the four files. Expect NoMethodError for `each_csv_record`.
- [ ] **Step 3:** Implement `Input` and the four method modules, and add them to `Refinements` and `extend_core!`. Keep `Input` within the house metrics by splitting the line gathering from the record building.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Run the suite 5 more times, and once with `MT_CPU=32`, to confirm the pipe and file tests are not flaky.
- [ ] **Step 5:** Commit: "Stream CSV records lazily from any IO, string or file, a line at a time".

### Task 7: Pipelines stream end to end

**Files:**
- Test: `test/mila/csv/pipeline_test.rb` (new, class `PipelineTest`)
- Modify: `lib/mila/csv/document.rb` only if a test fails

**Interfaces:**
- Consumes: Task 6's `each_csv_record` and the existing `write_csv`.
- Produces: no new API. These tests pin the guarantees that make mila usable like mlr: lazy in, lazy out, one pass, unchanged on a round trip, and pipe errors left to the caller.

- [ ] **Step 1: Write the tests:**

```ruby
def test_filter_and_add_a_column
  out = StringIO.new
  StringIO.new("id,total\n1,20\n2,35\n3,5\n")
          .each_csv_record
          .select { it[:total].to_i > 10 }
          .map { it.merge(tax: it[:total].to_i / 10) }
          .write_csv(out)

  assert_equal "id,total,tax\n1,20,2\n2,35,3\n", out.string
end

def test_round_trip_is_unchanged
  text = "id,note\n1,\"a, b\"\n2,\n"
  out = StringIO.new
  text.each_csv_record.write_csv(out)

  assert_equal text, out.string
end

def test_write_csv_writes_each_row_before_reading_the_next
  out = StringIO.new
  source = Enumerator.new do |y|
    y << { id: 1 }
    raise "stopped"
  end
  error_from { source.lazy.write_csv(out) }

  assert_equal "id\n1\n", out.string
end

def test_closed_pipe_raises_epipe
  reader, writer = IO.pipe
  reader.close

  assert_raises(Errno::EPIPE) { [{ id: 1 }].write_csv(writer) }
end
```

- [ ] **Step 2:** Run the file. Any failure is a bug in Task 6 or in `Document`: fix it there with this test as the failing one, and don't change the test.
- [ ] **Step 3:** Run `bundle exec rake` and expect it to pass. Commit: "Pin that CSV pipelines stream end to end and round-trip unchanged".

**Ruling:** `write_csv` leaves `Errno::EPIPE` (downstream `| head`) and flushing to the caller and the IO (`$stdout.sync = true` for live output). Swallowing errors would be a silent failure, and flushing every row costs every user. If wrong, it costs a documented `flush:` option.

### Task 8: Pull the column decision out of `Document`

**Files:**
- Create: `lib/mila/csv/layout.rb`
- Modify: `lib/mila/csv/document.rb`
- Test: `test/mila/csv/layout_test.rb` (new, class `LayoutTest`); every existing CSV test must pass unchanged

**Interfaces:**
- Produces:
  - `Mila::CSV::Layout.for(record, headers:) -> Layout`, a `Data` built once from the first item.
  - `Layout#column_names -> Array[Symbol]`, the names to write or check rows against.
  - `Layout#header_item? -> bool`, true when the first item is the header row rather than data.
  - `Layout#values? -> bool`, true when the collection is written as one line of values.
  - `Document` keeps its public API and asks `Layout` instead of its private `find_columns`, `read_header_row`, `taken_as_headers?`, `build_header_row` and `reject_misfit_headers`, which move or disappear.
  - Layout is internal, so it gets no signature.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_hash_columns = assert_equal([:id, :total], Layout.for(Record.new({ id: 1, total: 2 }), headers: true).column_names)
def test_array_first_item_is_the_header = assert_predicate(Layout.for(Record.new([:id]), headers: true), :header_item?)
def test_array_without_headers_is_data = refute_predicate(Layout.for(Record.new([:id]), headers: false), :header_item?)
def test_value_layout = assert_predicate(Layout.for(Record.new(1), headers: true), :values?)
```

- [ ] **Step 2:** Run them. Expect `uninitialized constant Mila::CSV::Layout`.
- [ ] **Step 3:** Extract the logic. Target: no nested `yield`s passing the first item through three methods, and a `Document` of about 150 lines or fewer.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass with every earlier test unchanged. Commit: "Decide a CSV document's columns once, in Layout".

### Task 9: README and the `extend_core!` contract

**Files:**
- Modify: `README.md` (CSV section), `lib/mila/csv.rb` (the `extend_core!` doc)

- [ ] **Step 1:** Rewrite the README's CSV section as examples. It should show, from the earlier tasks:
  - `require "mila/core_ext/csv"` and `using Mila::CSV::Refinements` as the first two lines;
  - `{ id: 1 }.to_csv`;
  - an array of hashes;
  - a nested hash;
  - an mlr-style pipeline: `$stdin.each_csv_record.select { ... }.write_csv($stdout)`;
  - a one-liner: `ruby -rmila/core_ext/csv -e '$stdin.each_csv_record.map { it.merge(seen: true) }.write_csv($stdout)'`.
- [ ] **Step 2:** In `extend_core!`'s doc, add an example showing it replaces the csv gem's `Array#to_csv` in the whole process: `[[1, 2]].to_csv # => raises Mila::CSV::Error, ...` next to `[1, 2].to_csv # => "1,2\n"`.
- [ ] **Step 3:** Check the README's examples by running each `# =>` line with `ruby -Ilib -rmila -e 'using Mila::CSV::Refinements; ...'`; each must print what it claims. Run `bundle exec rake` and expect it to pass.
- [ ] **Step 4:** Commit: "Show CSV writing, reading and pipelines in the README". Push.

## Not in this plan

- Turning dotted columns back into nested hashes when reading (mlr unflattens only for JSON output).
- A `mila` command-line executable. The `ruby -rmila/core_ext/csv -e` one-liner covers it until that proves too clumsy.
- Type inference when reading (mlr's numbers and strings). `converters: :numeric` passes through.
