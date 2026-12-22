# PR #5 Review Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix every finding of the 2026-12-15 five-agent review of PR #5 (CSV that works like to_json), so the PR can merge with no open findings.

**Architecture:** First fix the shape of the code. Reading moves into a private `Input` class. The `headers` option becomes one `Heading` value instead of being threaded through three layers. `Layout` splits off a `ValueLine`. Concepts get one name each. Then fix the data-loss and contract bugs on top of that shape, and finish with test gaps and docs.

**Tech Stack:** Ruby 4.0, Ruby's `csv` gem, Minitest, RBS, rubocop. Run everything with `bundle exec rake`.

**Spec:** The review summary of 2026-12-15 in the session that wrote this plan. Each task below quotes the findings it fixes. The earlier plan, `docs/superpowers/plans/2026-12-13-csv-ergonomics.md`, describes the feature itself.

## Global Constraints

- Worktree `/workspace/mila_wts/csv-ergonomics`, branch `csv-ergonomics`, PR #5. Commit after every task and push at the end of each task. Never amend, rebase or force-push.
- CLAUDE.md rules:
  - Naming comes first.
  - A method that takes arguments is never a bare noun.
  - At most one positional argument.
  - No class names that are plural, end in "s" or end in "er"/"or".
  - Prefer delegation to threading arguments.
  - No comments in tests, and one assertion per test.
  - No leaky abstractions.
- Every new test class starts with `parallelize_me!`. To check a raised error, tests use `include Support::Rescue` and `error_from { ... }`, or `assert_raises`.
- Docs are Active Support style: mostly `# =>` examples. Write an error as `# => raises Klass, "message"`, with the exact message.
- RBS in `sig/` covers the public API only. `Input`, `Item`, `Heading`, `Layout`, `ValueLine` and `RowSequence` are `private_constant` and have no RBS.
- Mila has no users: rename freely, with no shims.
- Bad data raises `Mila::CSV::Error`; misuse of the API raises `ArgumentError`. An error raised by the caller's own block or converter passes through unchanged, with its original class and message.
- `bundle exec rake` must pass at the end of every task: 956+ tests, rubocop, `rbs validate`.

## Review Focus

1. **A converter or header converter that returns nil or raises a non-StandardError.** Only `StandardError`s are wrapped and unwrapped; `Interrupt` must still propagate as itself. Test in Task 2.
2. **A row whose last field is genuinely empty (`"a,b\n1,\n"`).** This must not be mistaken for a short row. Test in Task 3.
3. **A quoted field spanning lines that ends in an empty field.** The short-row check re-reads `csv.line`, and that text has to be the whole record. Test in Task 3.
4. **Round-tripping `[{ a: { b: 1 } }].to_csv.each_csv_record`.** It must give `{"a.b": "1"}`. Test in Task 5.
5. **`CSV::Table#to_csv` under the core extension with `write_headers: false`.** The stdlib keyword must still work. Test in Task 11.

## Not in this plan

- **Encoding findings on write:** `Encoding::CompatibilityError` is not wrapped, and invalid UTF-8 is written as-is. David decided this in d3a99b3 ("Leave encodings on write to Ruby's CSV ... text it cannot join raises CSV's own Encoding::CompatibilityError"). Raise it with David at handoff; do not change it here.
- **Reading an IO a second time yields nothing:** this is how an IO behaves. Task 1 fixes the doc that claims otherwise.

---

### Task 1: Read through a private `Input`

Fixes: `InputMethods` exposes 8 public helper methods (code, types). The doc's "reads it anew each time" claim is false for an IO (comments, errors). `next_row(rows)` is a noun method that takes an argument (code).

**Files:**
- Create: `lib/mila/csv/input.rb`
- Modify: `lib/mila/csv/input_methods.rb` (keep only `each_csv_record`, `each_tsv_record`)
- Test: `test/mila/csv/input_test.rb`

**Interfaces:**
- Produces: `Mila::CSV::Input < Data.define(:source, :options)`, a `private_constant`.
  - `Input.for(source, **options) -> Input` merges `headers: true`, verifies headers (raises `ArgumentError`), and adds `SYMBOL_HEADER` when `headers == true`.
  - `#each { |record| } -> self`. Without a block it returns `enum_for(:each)`.
  - Private methods: `verify_headers`, `split_headers`, `named_once?(names)` (was `each_named_once?`), `open_csv(&)`, `read_next(rows)` (was `next_row`), `build_record(row, names:)`.
  - `SYMBOL_HEADER` moves here as a private constant.
- `InputMethods#each_csv_record` becomes `records = Input.for(self, **options).each.lazy`, followed by the existing block handling.

- [ ] **Step 1: Write the failing test** in `InputTest`:

```ruby
def test_input_methods_has_no_module_functions
  assert_empty InputMethods.singleton_methods
end
```

- [ ] **Step 2:** Run `bundle exec ruby -Itest -Ilib test/mila/csv/input_test.rb`. Expect it to fail, listing `read_records` and the other helpers.
- [ ] **Step 3:** Move the helpers into `Input` as private instance methods. They read `source` and `options` from `self`, so drop the `options:` keyword from each. The `each_csv_record` rdoc becomes: "...returns the records as an `Enumerator::Lazy`, which reads a String or Pathname anew each time and an IO from where it stands."
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass.
- [ ] **Step 5:** Commit: "Read CSV through a private Input, leaving InputMethods only its two methods".

### Task 2: Errors from the caller's converters pass through

Fixes: a converter that raises `StopIteration` silently ends the read; a converter's `CSV::MalformedCSVError` is rewrapped as `Mila::CSV::Error` (errors).

**Files:** Modify `lib/mila/csv/input.rb`. Test: `test/mila/csv/input_test.rb`.

**Interfaces:** Produces the private `Input::ConversionFailure < StandardError`, which carries the original error as its `cause`.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_converter_stop_iteration_passes_through
  converter = ->(field) { field == "2" ? raise(StopIteration) : field }

  assert_raises(StopIteration) { "a\n1\n2\n3\n".each_csv_record(converters: [converter]).to_a }
end

def test_converter_malformed_csv_error_passes_through
  converter = ->(_field) { raise ::CSV::MalformedCSVError.new("mine", 1) }

  assert_equal "mine in line 1.", error_from { "a\n1\n".each_csv_record(converters: converter).to_a }.message
end

def test_converter_malformed_csv_error_keeps_its_class
  converter = ->(_field) { raise ::CSV::MalformedCSVError.new("mine", 1) }

  assert_instance_of ::CSV::MalformedCSVError, error_from { "a\n1\n".each_csv_record(converters: converter).to_a }
end

def test_header_converter_error_passes_through
  converter = ->(_name) { raise KeyError, "mine" }

  assert_raises(KeyError) { "a\n1\n".each_csv_record(header_converters: converter).to_a }
end

def test_converter_interrupt_passes_through
  converter = ->(_field) { raise Interrupt }

  assert_raises(Interrupt) { "a\n1\n".each_csv_record(converters: converter).to_a }
end
```

- [ ] **Step 2:** Run them. Expect the first to fail, returning `[{a: "1"}]`. Expect the second and third to fail with `Mila::CSV::Error`.
- [ ] **Step 3:** In `Input.for`, wrap every callable in `options[:converters]` and `options[:header_converters]`. A converter may be a single value or an Array; leave Symbols and `SYMBOL_HEADER` alone. CSV calls a converter as `converter.arity == 1 ? converter[field] : converter[field, info]`, so a wrapper must keep the arity: `->(field) { guard { converter[field] } }` or `->(field, info) { guard { converter[field, info] } }`. `guard` rescues `StandardError` and raises it as `ConversionFailure`. In `#each`, `rescue ConversionFailure => e` and `raise e.cause`.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass.
- [ ] **Step 5:** Commit: "Let errors from the caller's converters pass through a read unchanged".

### Task 3: Short rows raise and blank lines are skipped

Fixes: short rows and blank lines are silently padded with nil, while wide rows raise (errors). mlr also rejects a data line whose length does not match its header.

**Files:** Modify `lib/mila/csv/input.rb` (`build_record`). Test: `test/mila/csv/input_test.rb`.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_short_row_raises
  assert_equal "row [\"1\"] has fewer fields than there are headers; read with headers: false to keep ragged rows",
               error_from { "a,b,c\n1\n".each_csv_record.to_a }.message
end

def test_short_row_under_given_headers_raises
  assert_raises(Error) { "1\n".each_csv_record(headers: [:a, :b]).to_a }
end

def test_skips_blank_lines
  assert_equal [{ a: "1", b: "2" }], "a,b\n\n1,2\n".each_csv_record.to_a
end

def test_blank_line_raises_without_skip_blanks
  assert_raises(Error) { "a,b\n\n1,2\n".each_csv_record(skip_blanks: false).to_a }
end

def test_trailing_empty_field_is_not_short
  assert_equal [{ a: "1", b: nil }], "a,b\n1,\n".each_csv_record.to_a
end

def test_quoted_multiline_field_with_trailing_empty_field_is_not_short
  assert_equal [{ a: "x\ny", b: nil }], "a,b\n\"x\ny\",\n".each_csv_record.to_a
end
```

- [ ] **Step 2:** Run them. Expect the short-row and blank-line tests to fail with padded `nil` records.
- [ ] **Step 3:** Default `skip_blanks: true` in `Input.for` whenever headers are on; a caller's `skip_blanks` still wins. In `build_record`, CSV has already padded the row, so a field count cannot be read off it. Check only when `row.fields.last.nil?`: re-parse `csv.line` with `::CSV.parse_line(line, **options.slice(:col_sep, :quote_char, :row_sep))` and raise when that has fewer fields than `names`. A blank line re-parses to `nil`, which counts as 0 fields. `build_record` then needs the CSV object. Make it `build_record(row, csv:)`, using `csv.headers` and `csv.line`, so it still takes one positional argument.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Run the input tests once with `MT_CPU=32`.
- [ ] **Step 5:** Commit: "Raise for a read row with fewer fields than headers, and skip blank lines".

### Task 4: Check every `headers:` value on read

Fixes: `headers: 5` is accepted on read (errors). `verify_headers`'s doc overclaims (comments). Test gaps 4 and 6 (tests).

**Files:** Modify `lib/mila/csv/input.rb`. Test: `test/mila/csv/input_test.rb`.

- [ ] **Step 1: Write the tests:**

```ruby
def test_rejects_headers_of_another_type
  assert_equal "headers must be true, false, a String or an Array of Strings or Symbols, not 5",
               error_from { "a\n1\n".each_csv_record(headers: 5) }.message
end

def test_rejects_given_headers_that_differ_by_spaces
  assert_raises(ArgumentError) { "1,2\n".each_csv_record(headers: ["a", " a"]) }
end

def test_splits_string_headers_with_quote_char
  assert_equal [{ "x,y" => "1", "z" => "2" }], "1,2\n".each_csv_record(headers: "'x,y',z", quote_char: "'").to_a
end
```

Given headers keep their own type, so the keys here are the Strings `"x,y"` and `"z"`.

- [ ] **Step 2:** Run them. Expect the first to fail, because nothing raises.
- [ ] **Step 3:** In `verify_headers`, raise unless `headers` is `true`, `false`, a String or an Array, using the message above. Change its rdoc to "Raises ArgumentError unless the given `headers` are text, at least one, none blank, each named once." Change `named_once?`'s rdoc to "Returns whether `names` are text, at least one, none blank, and none repeated."
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Reject read headers that are not true, false, a String or an Array".

### Task 5: Nested names read back as they were written

Fixes: `a.b` reads back as `:ab`, so `"a.b,ab"` raises a duplicate error naming `:ab` (errors).

**Files:** Modify `lib/mila/csv/input.rb` (`SYMBOL_HEADER`). Test: `test/mila/csv/input_test.rb`.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_keeps_dots_in_header_names
  assert_equal [{ "a.b": "1" }], "a.b\n1\n".each_csv_record.to_a
end

def test_round_trips_nested_hashes
  assert_equal [{ "a.b": "1" }], [{ a: { b: 1 } }].to_csv.each_csv_record.to_a
end
```

- [ ] **Step 2:** Run them. Expect `{ab: "1"}`.
- [ ] **Step 3:** Keep `.` in `SYMBOL_HEADER`'s character class (`/[^[:word:]\s.]/`). Check that the existing punctuation-trimming tests still pass, and update any test whose header contains a dot to the new name.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Keep the dots of nested header names when reading".

### Task 6: One name per concept

Fixes:
- "record" means three things.
- `column_names` means two things.
- `Mila::CSV::EnumerableMethods` clashes with `Mila::CoreExtension::EnumerableMethods`, and it carries a wrong `: ::Enumerable` self type.

(types, comments)

**Files:**
- Rename `lib/mila/csv/record.rb` → `item.rb`, `test/mila/csv/record_test.rb` → `item_test.rb` and `record_nesting_test.rb` → `item_nesting_test.rb`.
- Rename `lib/mila/csv/enumerable_methods.rb` → `output_methods.rb`, and the same for its `.rbs` and its test.
- Modify `layout.rb`, `row_sequence.rb`, `document.rb`, `record_methods.rb`, `refinements/csv.rb`, `core_extension/csv.rb` and `README.md`.

**Interfaces:**
- Produces:
  - `Mila::CSV::Item`: was `Record`. Its reader `item` becomes `object`, and `column_names` becomes `field_names`.
  - `Layout#field_names`: was `Layout#column_names`.
  - `Mila::CSV::OutputMethods`: was `EnumerableMethods`. Drop the self type in the RBS.
- `RecordMethods` and `InputMethods` keep their names. A "record" is now one row of fields, on both read and write.

- [ ] **Step 1:** Rename with `git mv`, then replace the names across `lib sig test README.md`. Rename local variables called `record` that hold an `Item` to `item`, and keep the error messages' "is a record" wording. Rename the test classes to `ItemTest` and `ItemNestingTest`, and each `test_column_names_*` in them to `test_field_names_*`.
- [ ] **Step 2:** `grep -rnw "Record\|EnumerableMethods" lib/mila/csv sig/lib/mila/csv test/mila/csv lib/mila/refinements/csv.rb lib/mila/core_extension/csv.rb` prints nothing outside `RecordMethods` and `Mila::CoreExtension::EnumerableMethods`. `grep -rn "column_names" lib/mila/csv` shows only `Document#column_names`.
- [ ] **Step 3:** Run `bundle exec rake` and expect it to pass. Commit: "Call the wrapped object an Item, its names field_names, and the writing methods OutputMethods".

### Task 7: Decide `headers` once, in a `Heading`

Fixes:
- `headers` is type-checked about ten times across three layers (types).
- `rows(named:)` is a noun method that takes an argument (code).
- `Document#to_table` reaches through `RowSequence#layout` (types).
- `Document#column_names` decides the names a second time (types).

**Files:**
- Create: `lib/mila/csv/heading.rb`, `test/mila/csv/heading_test.rb`
- Modify: `document.rb`, `row_sequence.rb`, `layout.rb`

**Interfaces:**
- Produces: `Mila::CSV::Heading < Data.define(:given, :written, :table)`, a `private_constant`.
  - `Heading.for(headers, write_headers: true) -> Heading` raises `ArgumentError` with `Document`'s current message.
  - `#given_names -> Array[Symbol] | nil`
  - `#first_item_names? -> bool`: true for `headers: true`.
  - `#first_item_data? -> bool`: true for `headers: false`.
  - `#written? -> bool`
  - `#table? -> bool`
  - `#for_table -> Heading`: `with(written: true, table: true)`.
- `RowSequence.new(source, heading:)` with no `layout` reader. `Layout.new(first, heading:)`. Add `Layout#column_names`, the names a header row writes: given names, or field names.
- `Document` keeps `headers` as its member, for `Document.for` and the RBS, and builds `heading` from it once. Its private `rows` takes no arguments.
- When `heading.table?` and the first item is a value, `RowSequence` raises the error `verify_table` raises today. `verify_table` is deleted.

- [ ] **Step 1: Write the tests:**

```ruby
def test_given_names_are_symbols
  assert_equal [:a, :b], Heading.for(["a", :b]).given_names
end

def test_rejects_nil
  assert_raises(ArgumentError) { Heading.for(nil) }
end

def test_rejects_repeated_given_names
  assert_equal "headers must name each column once, not [:a, \"a\"]",
               error_from { Heading.for([:a, "a"]) }.message
end

def test_not_written_without_write_headers
  refute_predicate Heading.for(true, write_headers: false), :written?
end

def test_for_table_is_written
  assert_predicate Heading.for(false).for_table, :written?
end
```

Add this to `DocumentTest`:

```ruby
def test_column_names_of_empty_source_with_given_headers
  assert_equal [:a], Document.for([], headers: ["a"]).column_names
end
```

Also delete `test_self_for_turns_headers_on`, `test_self_for_keeps_given_headers` and `test_self_for_without_headers` (`document_test.rb`), and `test_to_csv_document_without_headers` (`output_methods_test.rb`). They only read back what was passed in.

- [ ] **Step 2:** Run them. Expect `uninitialized constant Mila::CSV::Heading`.
- [ ] **Step 3:** Implement `Heading` and replace every `headers ==`, `is_a?(Array)` and `@named` test in `Layout` and `RowSequence` with `Heading` predicates. Name `Heading.for`'s `write_headers:` argument after the option `Document` reads it from. `Document#column_names` returns `heading.given_names` for an empty source; otherwise it asks the first item's `Layout#column_names`.
- [ ] **Step 4:** Confirm `grep -n "is_a?(Array)\|== true\|== false" lib/mila/csv/layout.rb lib/mila/csv/row_sequence.rb` prints nothing. Run `bundle exec rake` and expect it to pass.
- [ ] **Step 5:** Commit: "Decide headers once in a Heading, and let RowSequence raise for a table of values".

### Task 8: A line of values is a `ValueLine`, not a mode of `Layout`

Fixes: `Layout` is two types switched by `values?`, and `RowSequence` branches on that switch and keeps `@line` (types). `Layout` reaches into `Item`'s `EMPTY` placeholder (types).

**Files:**
- Create: `lib/mila/csv/value_line.rb`
- Modify: `layout.rb`, `row_sequence.rb`, `item.rb`

**Interfaces:**
- Produces: `Mila::CSV::ValueLine`, a `private_constant`.
  - `ValueLine.new(first, heading:)` raises `"headers name columns, but the first item, ..., is a value"` for given names, and the table error when `heading.table?`.
  - `#add(item)` raises the "is a record" error for a structured item.
  - `#to_a -> Array`
- `Layout` loses `values?`, `value_for`, `reject_given_headers` and the values branch of `first_row`.
- `RowSequence` picks `ValueLine` or `Layout` from `first.structured?`.
- `Item#extra_names_beyond(field_names) -> Array[Symbol]` replaces `Layout#find_extra_fields` and `stands_for_nested?`. `Item.empty_hash?` is deleted.

- [ ] **Step 1:** This refactor changes no behavior, so write no new tests. Every existing value-line test in `document_value_test.rb` must still pass unchanged.
- [ ] **Step 2:** Implement, then confirm `grep -n "values?\|empty_hash?" lib/mila/csv` prints nothing.
- [ ] **Step 3:** Run `bundle exec rake` and expect it to pass. Commit: "Write a line of values through ValueLine, and let Item find its own extra fields".

### Task 9: Repeated column names raise on write

Fixes: duplicate columns are written silently, and values can swap columns (errors).

**Files:** Modify `item.rb` and `layout.rb`. Test: `test/mila/csv/item_nesting_test.rb`, `document_column_test.rb`.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_nested_name_repeating_a_dotted_key_raises
  assert_equal "item {\"a.b\" => 1, a: {b: 2}} has the field name :\"a.b\" more than once",
               error_from { [{ "a.b" => 1, a: { b: 2 } }].to_csv }.message
end

def test_string_and_symbol_keys_of_one_name_raise
  assert_raises(Error) { [{ a: 1, "a" => 2 }].to_csv }
end

def test_header_row_repeating_a_name_raises
  assert_raises(Error) { [[:a, :a], [1, 2]].to_csv }
end

def test_given_headers_repeating_a_name_raise
  assert_raises(ArgumentError) { [{ a: 1, b: 2 }].to_csv(headers: [:a, :a]) }
end
```

- [ ] **Step 2:** Run them. Expect each to return CSV text instead of raising.
- [ ] **Step 3:** `Item#read_fields` raises, using the message above, when the flattened names repeat. `Layout` raises the `Error` `"header row [:a, :a] names :a more than once"` for a header row that repeats a name. Task 7's `Heading.for` already rejects repeated given names.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Raise when a written item or header row repeats a column name".

### Task 10: A duck-typed record with mismatched names and values raises

Fixes: `names.zip(values)` drops or pads fields (errors).

**Files:** Modify `item.rb`. Test: `test/mila/csv/item_test.rb`.

- [ ] **Step 1: Write the failing tests.** `Pairs` is a test-local `Struct.new(:keys, :values)`:

```ruby
def test_more_values_than_names_raises
  assert_equal "item #{Pairs.new([:a], [1, 2]).inspect} has 1 field name but 2 values",
               error_from { [Pairs.new([:a], [1, 2])].to_csv }.message
end

def test_fewer_values_than_names_raises
  assert_raises(Error) { [Pairs.new([:a, :b], [1])].to_csv }
end
```

A Struct responds to `members` as well as `keys`. `NAME_SOURCES` tries `:keys` first, so `keys` wins.

- [ ] **Step 2:** Run them and expect a failure.
- [ ] **Step 3:** In `read_fields`, raise when the counts differ. Write the message's "field name" as "field names" and "value" as "values" when the count is not 1.
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Raise for an item with a different number of field names and values".

### Task 11: The core extension leaves `CSV::Row#to_csv` and `CSV::Table#to_csv` alone

Fixes: under `require "mila/core_extension/csv"`, the stdlib's `fields.to_csv` goes through mila's `Array#to_csv` (code).

**Files:**
- Create: `lib/mila/csv/row_methods.rb`, the private-to-the-gem module `Mila::CSV::RowMethods`, with `#to_csv(**options) = ::CSV.generate_line(fields, **options)`.
- Modify: `lib/mila/core_extension/csv.rb` (`::CSV::Row.prepend Mila::CSV::RowMethods`) and its header comment.
- Test: `test/mila/core_extension/require_test.rb`, using its `run_ruby(script, library:)`.

`CSV::Table#to_csv` calls `headers.to_csv` and `row.fields.to_csv` on plain arrays. Give `RowMethods` a sibling `TableMethods#to_csv(write_headers: true, limit: nil, **options)` that mirrors the csv gem's body (`csv/lib/csv/table.rb:1004`) but builds each line with `::CSV.generate_line`.

- [ ] **Step 1: Write the failing tests:**

```ruby
def test_csv_keeps_stdlib_row_to_csv
  script = 'print CSV::Row.new(%w[a b], [{x: 1}, 2]).to_csv'

  assert_equal "{x: 1},2\n", run_ruby(script, library: "mila/core_extension/csv")
end

def test_csv_keeps_stdlib_table_to_csv
  script = 'print CSV::Table.new([CSV::Row.new(%w[a b], [[1], 2])]).to_csv(write_headers: false)'

  assert_equal "[1],2\n", run_ruby(script, library: "mila/core_extension/csv")
end
```

- [ ] **Step 2:** Run them and expect a `Mila::CSV::Error`.
- [ ] **Step 3:** Implement, and add one sentence to the header comment: "`CSV::Row` and `CSV::Table` keep writing as the csv gem does."
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Keep the csv gem's own Row and Table to_csv under the core extension".

### Task 12: Close the remaining test gaps

Fixes: test gaps 1, 2, 3 and 5; weak tests; the duplicate test name. The code reviewer's "renamed text header row is written as data" finding is resolved here by pinning and documenting that behavior.

**Files:** `test/mila/csv/document_column_test.rb`, `document_test.rb`, `document_table_test.rb`, `output_methods_test.rb`, `item_nesting_test.rb`, `core_extension_test.rb`; `lib/mila/csv/document.rb` (rdoc).

- [ ] **Step 1: Add the tests.** Each must pass at once. If one fails, that is a bug: fix the code and leave the test unchanged.

```ruby
def test_text_first_row_renamed_by_given_headers_is_data
  assert_equal "first,last\nalice,smith\nbob,jones\n",
               [["alice", "smith"], ["bob", "jones"]].to_csv(headers: [:first, :last])
end

def test_writes_every_value_a_source_yields_per_item
  source = Enumerator.new { it.yield(:a, 1) }

  assert_equal "a,1\n", Document.for(source, headers: false).to_s
end

def test_nested_data_flattens_into_columns
  assert_equal "a.x\n1\n", [{ a: Data.define(:x).new(1) }].to_csv
end

def test_data_in_an_array_is_json
  assert_equal "a\n\"[{\"\"x\"\":1}]\"\n", [{ a: [Data.define(:x).new(1)] }].to_csv
end

def test_empty_source_with_given_headers_and_write_headers_off_is_empty
  assert_equal "", [].to_csv(headers: [:a], write_headers: false)
end
```

- [ ] **Step 2:** Delete `test_to_table` (`document_table_test.rb`) and `test_to_csv_document` (`output_methods_test.rb`), which only check the class. In `core_extension_test.rb`, rename `test_requiring_mila_patches_nothing` to `test_requiring_mila_adds_no_csv_methods`. In `item_nesting_test.rb`, give `test_frozen_literal_braces_after_a_nested_hash_are_kept` the exact message its unfrozen twin asserts.
- [ ] **Step 3:** In `Document.for`'s rdoc, add `Mila::CSV::Document.for([[:id, :total], [1, 20]], headers: [:a, :b]).to_s # => "a,b\nid,total\n1,20\n"` and change the prose to "given headers rename them, or pick them when they are the first item's own names; a first row of other names is data."
- [ ] **Step 4:** Run `bundle exec rake` and expect it to pass. Commit: "Pin renamed text rows, multi-value items, nested data and empty headed writes".

### Task 13: Docs say exactly what the code does

Fixes the comment reviewer's items 3–15 that no earlier task covered.

**Files:** `lib/mila/csv/document.rb`, `error.rb`, `output_methods.rb`, `item.rb`, `lib/mila.rb`, `lib/mila/csv.rb`, `lib/mila/core_extension/enumerable_methods.rb`, `hash_methods.rb`, `string_methods.rb`, `README.md`.

- [ ] **Step 1:** Make these edits:
  - **`to_table`:** narrow the rdoc to "the first hash, struct or data object" and add the example `Mila::CSV::Document.for([[:id], [1]], headers: false).to_table # => raises Mila::CSV::Error, "first item [:id] has no names to use as table headers; pass headers: true or an Array"`.
  - **`write`:** add the example `Mila::CSV::Document.for([{ id: 1 }]).write(Pathname("x")) # => raises ArgumentError, "write takes an IO; open a file to write to it, not #<Pathname:x>"`.
  - **Messages for every bare `# => raises` example**, each quoted exactly as the comment reviewer reported it:
    - `error.rb:7`
    - `document.rb:30`
    - `enumerable_methods.rb:19`
    - `hash_methods.rb:19` and `:137`
    - `string_methods.rb:90`
  - **`OutputMethods` intro:** "the methods that `using Mila::Refinements::CSV` and `require \"mila/core_extension/csv\"` add to collections, hashes, structs and data objects."
  - **`Item::EMPTY`:** add a one-line why-comment. Its identity, not its text, is what marks an empty nested hash.
  - **`lib/mila.rb`, at the `it.ignore(...)` line:** add one line saying the core extension files patch on `require` and are never autoloaded.
  - **`Layout#first_row`:** add "unless it is the header row".
  - **`RowSequence#each`:** delete "Yields each row."
  - **`lib/mila/csv.rb:8-9`:** align the `# =>` of these two lines with each other only.
  - **README:** keep "like Active Support's `core_ext`" only at lines 18-19.
- [ ] **Step 2:** Run every changed `# =>` example with `bundle exec ruby -Ilib -e 'require "mila"; using Mila::Refinements::CSV; p(...)'`. Each must print what it claims. Run `bundle exec rake` and expect it to pass.
- [ ] **Step 3:** Commit: "Make every CSV doc example and claim match the code".

### Task 14: Name the Keepa core extension after its refinement

Fixes: `core_extension/time.rb` installs `Mila::Refinements::Keepa`. Every other pair shares one name (comments).

**Files:** `git mv lib/mila/core_extension/time.rb lib/mila/core_extension/keepa.rb`. Modify `core_extension/all.rb`, the README table row, and `test/mila/core_extension/require_test.rb` (`library: "mila/core_extension/keepa"`, with the test names renamed to `test_keepa_patches_*`).

- [ ] **Step 1:** Rename the file and update every reference. Confirm `grep -rn "core_extension/time" lib test README.md sig` prints nothing.
- [ ] **Step 2:** Run `bundle exec rake` and expect it to pass. Commit: "Require the Keepa core extension as mila/core_extension/keepa". Push.

### After the last task

- [ ] Rerun `/pr-review-toolkit:review-pr` on the branch. Fix any finding the same way, then run the simplifier. Update the PR description's test count.
