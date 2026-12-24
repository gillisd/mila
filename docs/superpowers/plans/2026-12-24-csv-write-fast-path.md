# CSV Write Fast Path Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Write a record whose fields match the first record's straight through, so that a collection of same-shaped records writes at close to the speed of Ruby's `CSV`.

**Architecture:** A new private `Mila::CSV::Schema` remembers the first record's class and field names and answers one question: are this object's values already the row? `Layout#add` takes the raw object, asks the schema, and yields the values when it says yes; otherwise it builds an `Item` and goes the way it goes today. Output is identical either way, so every existing test keeps passing.

**Tech Stack:** Ruby 4.0, stdlib `csv` and `benchmark`, Minitest, rubocop with the house config (Kaizo cops), RBS for public API only.

**Spec:** none on disk. The requirement comes from the conversation of 2026-12-24 and the benchmark of 2026-12-22, restated here:

- With no `headers:` given, columns are inferred from the first record and every later record is assumed to have the same schema.
- Structs, data objects and records from `each_csv_record` always match the first; only hand-built hashes can differ (omitted keys, another key order).
- A record that visibly matches the first is written straight through. One that does not is matched by name as today: a missing field is blank, a field with no column raises.
- Writes took about 2.5× as long as Ruby's `CSV` (400,000 rows × 8 columns: 13.84 s against 5.51 s). Profiling 100,000 hashes on this branch: `write_csv` 2.48 s, Ruby's `CSV` 0.87 s, of which `Item.new` is 1.20 s and `pick_cells` 0.35 s. Comparing keys and checking the values for nesting costs 0.12 s.

## Global Constraints

- Branch `csv-fast-path`, worktree `/workspace/mila_wts/csv-fast-path`, based on `csv-simplify` (PR #6). Commit after every task and push.
- No behaviour change: for every input, the string written is the same before and after. No existing test is edited or deleted.
- House rules from `CLAUDE.md`: a method that takes arguments is not named as a bare noun; at most one positional argument; class names do not end in S, er or or; no comments in tests; one assertion per test.
- `Schema` is `private_constant` and `# :nodoc:`; it gets no file in `sig/`.
- Load mila's own files with `require_relative`; Zeitwerk loads `lib/mila/csv/schema.rb` by itself.
- No attribution lines in commits or the PR.
- `bundle exec rake` passes after every task: tests, rubocop with no offenses, `rbs:validate`.

## Review Focus

1. A later hash has the first record's keys but a nested hash as a value (`[{ a: 1 }, { a: { b: 2 } }]`): it must still raise `has fields [:"a.b"] that the first item has no column for`, not write JSON. Pinned in Task 2.
2. A later record has an array or set as a value: the cell is still JSON. Pinned in Task 2.
3. Given headers that are the first record's own names, as strings (`headers: ["id", "total"]`): the header row is written as given and rows go straight through. Pinned in Task 2.
4. Given headers that pick a subset or reorder: the fast path must not fire. Pinned in Task 2.
5. Two struct classes with the same members in one collection: the second is matched by name, not taken on trust. Pinned in Task 1.

---

### Task 1: `Schema`

**Files:**
- Create: `lib/mila/csv/schema.rb`
- Test: `test/mila/csv/schema_test.rb`

**Interfaces:**
- Consumes: `Item#shape` (`:record`, `:row` or `:value`), `Item#object`, `Item#field_names` (symbols, dotted for nested fields).
- Produces: `Schema.new(first)` where `first` is an `Item`; `Schema#values_of(object)` returns the Array of the object's values in column order, or nil when the object has to be matched by name.

`values_of` returns the values only when all of these hold; otherwise nil:

- the first item is a record and flat: its `field_names` are exactly its own names as symbols (nothing was flattened);
- `object.class` is the first object's class;
- for a Hash, `object.keys == ` the first hash's keys; for a `CSV::Row`, `object.headers == ` the first row's headers; a Struct or Data of the same class needs no further check;
- no value is a Hash, Array, Set, Struct, Data or `CSV::Row`.

Read the values with `values` for a Hash, `fields` for a `CSV::Row`, and `to_h.values` for a Struct or Data (a member may be called `values`).

- [ ] **Step 1: Write the failing tests**

`test/mila/csv/schema_test.rb`, class `Mila::CSV::SchemaTest < ::Minitest::Test`, with `parallelize_me!`, `Point = Struct.new(:x, :y)`, `Spot = Struct.new(:x, :y)`, `Pixel = Data.define(:x, :y)`, and this helper:

```ruby
def values_after(first, object)
  first_item = Item.new(first)
  Schema.new(first_item).values_of(object)
end
```

One test per line, each a single `assert_equal` or `assert_nil` on `values_after(first, object)`:

| Test | first | object | expected |
|---|---|---|---|
| `test_hash_with_the_same_keys` | `{ a: 1, b: 2 }` | `{ a: 3, b: 4 }` | `[3, 4]` |
| `test_hash_with_the_same_string_keys` | `{ "a" => 1 }` | `{ "a" => 3 }` | `[3]` |
| `test_hash_keeps_a_nil_value` | `{ a: 1, b: 2 }` | `{ a: 3, b: nil }` | `[3, nil]` |
| `test_hash_in_another_order` | `{ a: 1, b: 2 }` | `{ b: 4, a: 3 }` | nil |
| `test_hash_missing_a_key` | `{ a: 1, b: 2 }` | `{ a: 3 }` | nil |
| `test_hash_with_an_extra_key` | `{ a: 1 }` | `{ a: 3, c: 5 }` | nil |
| `test_hash_with_symbol_keys_after_string_keys` | `{ "a" => 1 }` | `{ a: 3 }` | nil |
| `test_hash_with_a_nested_hash` | `{ a: 1 }` | `{ a: { b: 2 } }` | nil |
| `test_hash_with_an_array` | `{ a: 1 }` | `{ a: [1, 2] }` | nil |
| `test_hash_with_a_set` | `{ a: 1 }` | `{ a: Set[1] }` | nil |
| `test_hash_with_a_struct` | `{ a: 1 }` | `{ a: Point.new(1, 2) }` | nil |
| `test_struct_of_the_same_class` | `Point.new(1, 2)` | `Point.new(3, 4)` | `[3, 4]` |
| `test_struct_of_another_class_with_the_same_members` | `Point.new(1, 2)` | `Spot.new(3, 4)` | nil |
| `test_data_of_the_same_class` | `Pixel.new(1, 2)` | `Pixel.new(3, 4)` | `[3, 4]` |
| `test_data_with_a_member_called_values` | `Data.define(:id, :values).new(1, 2)` | another instance of the same class with `(3, 4)` | `[3, 4]` |
| `test_csv_row_with_the_same_headers` | `::CSV::Row.new(%w[a b], [1, 2])` | `::CSV::Row.new(%w[a b], [3, 4])` | `[3, 4]` |
| `test_csv_row_with_other_headers` | `::CSV::Row.new(%w[a b], [1, 2])` | `::CSV::Row.new(%w[a c], [3, 4])` | nil |
| `test_hash_after_a_struct` | `Point.new(1, 2)` | `{ x: 3, y: 4 }` | nil |
| `test_record_after_a_nested_first_record` | `{ a: { b: 1 } }` | `{ a: { b: 2 } }` | nil |
| `test_flat_record_after_a_nested_first_record` | `{ a: { b: 1 } }` | `{ a: 2 }` | nil |
| `test_array_after_a_row` | `[1, 2]` | `[3, 4]` | nil |
| `test_value_after_a_value` | `1` | `2` | nil |

- [ ] **Step 2: Run the tests to see them fail**

Run: `bundle exec ruby -Ilib:test test/mila/csv/schema_test.rb`
Expected: every test errors with `NameError: uninitialized constant Mila::CSV::Schema`.

- [ ] **Step 3: Implement `Schema` in `lib/mila/csv/schema.rb`**

`class Schema # :nodoc:` inside `Mila::CSV`, followed by `private_constant :Schema`; `require "csv"` at the top. `initialize(first)` works out once whether the first item is a flat record and keeps its class and its own names; `values_of(object)` does only the comparisons listed above. Its class comment says what it is for: "Schema is the fields of the first record, by which a later record that has the same ones is written without being read field by field."

- [ ] **Step 4: Run the tests to see them pass**

Run: `bundle exec ruby -Ilib:test test/mila/csv/schema_test.rb`
Expected: 22 runs, 22 assertions, 0 failures, 0 errors.

- [ ] **Step 5: Run the whole suite**

Run: `bundle exec rake`
Expected: 1000 tests, 0 failures, 0 errors; `no offenses detected`; exit 0.

- [ ] **Step 6: Commit and push**

```bash
git add lib/mila/csv/schema.rb test/mila/csv/schema_test.rb
git commit -m "Add Schema, which knows when a record has the first record's fields"
git push -u origin csv-fast-path
```

---

### Task 2: Write matching records straight through

**Files:**
- Modify: `lib/mila/csv/layout.rb` (`initialize`, `add`)
- Modify: `lib/mila/csv/row_sequence.rb` (`each`)
- Test: `test/mila/csv/document_fast_path_test.rb` (new)

**Interfaces:**
- Consumes: `Schema.new(first)`, `Schema#values_of(object)` from Task 1.
- Produces: `Layout#add(object)` now takes the raw object of the collection, not an `Item`, and still yields the row. `Layout.new(first, names:)` is unchanged and still takes an `Item`.

- [ ] **Step 1: Write the tests**

`test/mila/csv/document_fast_path_test.rb`, class `Mila::CSV::DocumentFastPathTest < ::Minitest::Test`, with `parallelize_me!`, `include Support::Rescue`, and `Point = Struct.new(:x, :y)`.

The one test that fails before the change. `Item` reads a hash through `to_h`, and the fast path does not, so a second record whose `to_h` raises is only written when it goes straight through:

```ruby
def unreadable
  { a: 2 }.tap { it.define_singleton_method(:to_h) { raise "read field by field" } }
end

def test_a_record_with_the_first_records_keys_is_not_read_field_by_field
  assert_equal "a\n1\n2\n", Document.for([{ a: 1 }, unreadable]).to_s
end
```

The rest pin that the output does not change; they pass before and after:

```ruby
def test_a_record_in_another_order_after_a_matching_one_is_written_by_name
  document = Document.for([{ a: 1, b: 2 }, { a: 3, b: 4 }, { b: 6, a: 5 }])

  assert_equal "a,b\n1,2\n3,4\n5,6\n", document.to_s
end

def test_a_record_missing_a_key_is_blank_there
  assert_equal "a,b\n1,2\n3,\n", Document.for([{ a: 1, b: 2 }, { a: 3 }]).to_s
end

def test_a_nested_hash_in_place_of_a_value_raises
  assert_equal 'item {a: {b: 2}} has fields [:"a.b"] that the first item has no column for',
               error_from { Document.for([{ a: 1 }, { a: { b: 2 } }]).to_s }.message
end

def test_an_array_in_place_of_a_value_is_written_as_json
  assert_equal "a\n1\n\"[2,3]\"\n", Document.for([{ a: 1 }, { a: [2, 3] }]).to_s
end

def test_structs_are_written_in_member_order
  assert_equal "x,y\n1,2\n3,4\n", Document.for([Point.new(1, 2), Point.new(3, 4)]).to_s
end

def test_given_headers_that_are_the_records_own_names_are_written_as_given
  document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: ["id", "total"])

  assert_equal "id,total\n1,2\n3,4\n", document.to_s
end

def test_given_headers_that_pick_a_column_still_pick_it
  document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: [:total])

  assert_equal "total\n2\n4\n", document.to_s
end

def test_given_headers_that_reorder_still_reorder
  document = Document.for([{ id: 1, total: 2 }, { id: 3, total: 4 }], headers: [:total, :id])

  assert_equal "total,id\n2,1\n4,3\n", document.to_s
end

def test_write_converters_see_the_cells_of_a_matching_record
  doubled = -> { it.is_a?(Integer) ? it * 2 : it }
  document = Document.for([{ a: 1 }, { a: 2 }], write_converters: [doubled])

  assert_equal "a\n2\n4\n", document.to_s
end

def test_to_table_of_matching_records
  table = Document.for([{ a: 1 }, { a: 2 }]).to_table

  assert_equal [1, 2], table[:a]
end
```

- [ ] **Step 2: Run the tests**

Run: `bundle exec ruby -Ilib:test test/mila/csv/document_fast_path_test.rb`
Expected: 11 runs, 1 error: `test_a_record_with_the_first_records_keys_is_not_read_field_by_field` raises `RuntimeError: read field by field`. The other 10 pass.

- [ ] **Step 3: Give `Layout` a schema and take raw objects in `add`**

In `lib/mila/csv/layout.rb`:

- `initialize` keeps `@schema = Schema.new(first)` only when the columns are the first record's own fields in their own order, that is when `@keys == first.field_names`; otherwise `@schema` is nil. Given headers that pick or reorder therefore never take the fast path, and given headers that only restate the names do.
- `add(object)` first asks `@schema&.values_of(object)` and yields the values when there are some. Otherwise it builds `Item.new(object)` and does what `add` does today (verify the shape, verify the columns, yield by shape). Move today's body into a private method so `add` stays within the method length limit; name it with a verb, for example `add_item(item)`.
- Update the class comment with one sentence: a record that has the first record's fields is written as its values, without being read field by field.

In `lib/mila/csv/row_sequence.rb`, `each` builds an `Item` only for the first object, to start the layout, and passes every raw object to `layout.add`:

```ruby
@source.each_entry do
  layout ||= start(Item.new(it), &)
  layout.add(it, &)
end
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `bundle exec ruby -Ilib:test test/mila/csv/document_fast_path_test.rb`
Expected: 11 runs, 11 assertions, 0 failures, 0 errors.

- [ ] **Step 5: Run the whole suite**

Run: `bundle exec rake`
Expected: 1011 tests, 0 failures, 0 errors; `no offenses detected`; exit 0.

- [ ] **Step 6: Commit and push**

```bash
git add lib/mila/csv/layout.rb lib/mila/csv/row_sequence.rb test/mila/csv/document_fast_path_test.rb
git commit -m "Write a record that has the first record's fields straight through"
git push
```

---

### Task 3: Measure it

**Files:**
- Create: `benchmark/csv_write.rb`

**Interfaces:**
- Consumes: `write_csv` from `mila/core_extension/csv`.
- Produces: a script that prints, with `Benchmark.bm` from the `benchmark` gem, the time to write 100,000 records of 8 scalar fields to `File::NULL` four ways.

- [ ] **Step 1: Write `benchmark/csv_write.rb`**

It loads mila with `require_relative "../lib/mila/core_extension/csv"`, builds 100,000 hashes with these fields, and from them the same records as structs and as hashes with every second one's keys reversed:

```ruby
{ id: i, sku: "SKU-#{i % 5000}", buyer: "Buyer, #{i % 977}", email: "b#{i}@example.com",
  total: (i * 37) % 100_000, placed_on: "2026-12-#{(i % 28) + 1}", note: "said \"ok\" #{i}", paid: i.even? }
```

`Benchmark.bm(24)` reports four labels, each writing to `File.open(File::NULL, "w")`:

| Label | What runs |
|---|---|
| `csv gem, values` | `::CSV.new(io)`, then `<<` the keys once and each record's `values` |
| `mila, same hashes` | `hashes.write_csv(io)` |
| `mila, structs` | `structs.write_csv(io)` |
| `mila, mixed key order` | `mixed.write_csv(io)` |

- [ ] **Step 2: Run it on this branch and on `csv-simplify`**

Run: `bundle exec ruby benchmark/csv_write.rb` here, then `bundle exec ruby -I/workspace/mila_wts/csv-simplify/lib benchmark/csv_write.rb` after temporarily pointing the `require_relative` at that lib, or simply run the same script copied into the `csv-simplify` worktree.

Expected on this branch, from the profile in the spec: `mila, same hashes` and `mila, structs` take at most 1.5× the `real` time of `csv gem, values` (they took about 2.8× before); `mila, mixed key order` lies between the two, since half its records go by name. If same-shaped records take more than 1.5×, profile `Schema#values_of` before going on: the nesting check on every value is the likely cost, and checking the common scalar classes first is the fix to try.

- [ ] **Step 3: Run the whole suite**

Run: `bundle exec rake`
Expected: 1011 tests, 0 failures; `no offenses detected` with `benchmark/csv_write.rb` among the inspected files; exit 0.

- [ ] **Step 4: Commit, push and open the PR**

```bash
git add benchmark/csv_write.rb
git commit -m "Add a benchmark of CSV writing against the csv gem"
git push
gh pr create --base csv-simplify --head csv-fast-path --title "Write records that match the first straight through"
```

The PR body gives the four `real` times from Step 2 for both branches and says that output is unchanged for every input.
