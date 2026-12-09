# PR #2 Review Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Resolve every finding of the 2026-12-08 five-agent review of PR #2 (`master...reboot`): bugs, error handling, test gaps, stale docs and naming.

**Architecture:** One task per area of `lib/mila`, each a red-green TDD cycle ending in a commit. Behaviour fixes come first; the public renames come last so that fixes land under the current names and the renames are pure moves a reviewer can approve or reject on their own.

**Tech Stack:** Ruby 4.0, Minitest 6, Zeitwerk, RBS (`rake rbs:validate`), RuboCop, csv, flexor, mini_racer, benchmark-ips.

**Spec:** The review summary in the session of 2026-12-08 (no file). Each task names the finding it closes.

## Global Constraints

- `/workspace/mila_wts/mila/CLAUDE.md` rules are binding: naming first; methods with arguments are never bare nouns; at most one positional argument unless idiomatic; class names never plural and never end in -er/-or (exception classes ending in `Error` are the accepted idiom); prefer delegation and layering; no leaky abstractions.
- Tests: no comments, exactly one assertion per test, test classes follow `test/mila/**` layout and nesting (`module Mila; module CSV; class XTest < ::Minitest::Test`). Use `Support::Rescue#error_from { }` to assert on a raised error's message in a single assertion.
- Docs are ActiveSupport-style: examples, minimal prose, no per-parameter docs. Every doc example you touch must be true; run it.
- Misuse of the API (bad arguments, bad declarations) raises ArgumentError; bad data or a failing environment raises a Mila::Error subclass.
- Every changed public signature is mirrored in `sig/lib/mila/**.rbs`.
- `bundle exec rake` (test, rubocop, rbs:validate) passes before every commit.
- Commit after each task (or each step marked Commit). New commits only: no amending, rebasing or force-pushing. Push after each task. End every commit message with `Claude-Session: https://claude.ai/code/session_01NVL7FAgtewierK936rmhht`.

## Review Focus

1. A CSV source that can only be read once (`io.each_line`, a lazy map over it) is written completely, first item included.
2. A `keepaclient` that prints a warning on stderr but exits 0 still yields a parsed `Keepa::Response`.
3. Hashes with the same keys in different orders land under the right columns no matter which `headers:` option is used.
4. A typo in a `lock_writers` declaration (attribute or `on:`) fails loudly rather than protecting nothing.
5. Calling `Mila::Testing.configure` twice leaves earlier fixture directories untouched and includes each helper once.

Each line has its test in the owning task (Tasks 1, 2, 1, 7, 5).

## Decisions taken without a finding to fix

These were raised in review and deliberately left alone. Overrule any before execution.

- `ClassMethods`, `InstanceMethods`, `*Methods` (`EnumerableMethods`, `StringMethods`, …) and `Refinements` keep their plural names: they are the Ruby/Rails idiom for mixin and refinement holders, and rule 4 targets class names.
- `ReporterProxy` keeps its name (passes rule 5; "Reporter" is the benchmark gem's term).
- `Keepa::Response` keeps tolerating unknown and missing keys (documented intent), keeps `product` as a Flexor (no typed `Product` until something needs it), and keeps `timestamp` in milliseconds as Keepa sends it.
- Keepa's `-1` "no data" values are passed through unchanged.
- `Retry` keeps printing with `puts`; `retries` keeps requiring an Enumerator.
- `Lockable` keeps leaving writers unlocked when the locking method raises, and `dup` returning an unlocked copy while `clone` keeps the lock. Both are pinned by tests in Task 7.
- `Lockable` keeps locking through `singleton_class.prepend`, so a locked object cannot be Marshal-dumped, and frozen objects stay silently unlocked.
- `V8Session#eval_inline` keeps raising `ArgumentError` for a second body: it is a misuse of the API, like the argument checks.
- `Struct#to_csv` under the core extension keeps going through `EnumerableMethods` (a Struct is Enumerable); the extension is opt-in after Task 13.

---

### Task 1: CSV writes every item under the right column

Closes: explicit-headers/`headers: false` column order, single-pass sources losing the first row, `with_headers` twice, refinement breaking `[1, 20].to_csv`, non-text first row error, `NoMatchingPatternError`, self-contradicting empty-header message, useless `Not supported` message, `**options` that only accept `col_sep`, `Record#header?` meaning "is an Array".

**Files:**
- Modify: `lib/mila/csv/sink.rb`, `lib/mila/csv/record.rb`, `lib/mila/csv/refinements.rb`, `lib/mila/csv/setup.rb`, `lib/mila/csv/enumerable_methods.rb`
- Create: `lib/mila/csv/array_methods.rb`, `lib/mila/csv/error.rb`, `sig/lib/mila/csv/array_methods.rbs`, `sig/lib/mila/csv/error.rbs`
- Modify: `sig/lib/mila/csv/{sink,record,setup,enumerable_methods}.rbs`
- Test: `test/mila/csv/sink_test.rb`, `test/mila/csv/record_test.rb`, `test/mila/csv/refinements_test.rb`, `test/mila/csv/setup_test.rb`

**Interfaces:**
- Produces: `Mila::CSV::Sink < Data.define(:source, :headers, :col_sep)`, where `headers` is exactly what the caller gave (`true`, `false` or an Array of names); `Sink.for(enum, headers: true, col_sep: ",") -> Sink`; `#with_headers -> Sink` (`with(headers: true)`); `#with_delim(char)`; `#header_values -> Array[Symbol]` (reads the first item); `#write(io)`, `#to_s`, `#to_table` unchanged.
- Produces: `Mila::CSV::Record#positional?` (replaces `header?`), `#fields?`, `#header_values`, `#values`, `#values_at(*names)` (positional items return `values`).
- Produces: `Mila::CSV::ArrayMethods` (moved out of `Setup`; includes `EnumerableMethods`; flat arrays become one CSV line). Referencing it must not patch anything.
- Produces: `Mila::CSV::Error < Mila::Error`.
- Produces: `EnumerableMethods#to_csv/#to_tsv/#write_csv/#to_csv_table/#to_csv_stream` take `headers: true, col_sep: ","` instead of `**options`.

- [ ] **Step 1: Write the failing tests** in `test/mila/csv/sink_test.rb`

```ruby
def test_to_s_orders_values_by_the_first_item_under_given_headers
  assert_equal "x,y\n1,2\n4,3\n", Sink.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: [:x, :y]).to_s
end

def test_to_s_orders_values_by_the_first_item_without_headers
  assert_equal "1,2\n4,3\n", Sink.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: false).to_s
end

def test_to_s_writes_the_first_item_of_a_single_pass_source
  source = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }

  assert_equal "v\nx\ny\n", Sink.for(source).to_s
end

def test_with_headers_twice_writes_the_same_csv
  assert_equal "a\nx\ny\n", Sink.for([{ "a" => "x" }, { "a" => "y" }]).with_headers.to_s
end

def test_self_for_rejects_other_headers
  assert_equal "headers must be true, false or an Array, not nil", error_from { Sink.for([], headers: nil) }.message
end

def test_to_s_names_a_first_row_that_cannot_be_headers
  assert_equal "first row [1, 2] was taken as headers; pass headers: false to write it as data",
               error_from { Sink.for([[1, 2], [3, 4]]).to_s }.message
end

def test_to_s_names_a_first_item_without_fields
  assert_equal "first item {} has no fields to use as headers", error_from { Sink.for([{}]).to_s }.message
end
```

Replace `test_with_headers_keeps_stop_iteration_from_the_source` with the same assertion on `Sink.for(source).to_s` (building a Sink no longer reads its source). Add `include Support::Rescue` to the class.

In `test/mila/csv/record_test.rb`:

```ruby
def test_values_names_an_unsupported_item
  assert_equal "cannot write nil (NilClass) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row",
               error_from { Record.new(nil).values }.message
end

def test_values_raises_a_mila_error
  assert_kind_of Mila::Error, error_from { Record.new(nil).values }
end

def test_values_of_an_item_that_only_deconstructs_keys
  item = Object.new.tap { it.define_singleton_method(:deconstruct_keys) { |_| { a: 1 } } }

  assert_equal [1], Record.new(item).values
end
```

In `test/mila/csv/refinements_test.rb`:

```ruby
def test_to_csv_writes_a_flat_array_as_one_line
  assert_equal "1,20\n", [1, 20].to_csv
end
```

- [ ] **Step 2: Run them and see them fail**

Run: `bundle exec ruby -Itest -Ilib -e 'Dir["test/mila/csv/*_test.rb"].each { require_relative it }'`
Expected: the new tests fail (`"x,y\n1,2\n3,4\n"`, `"v\ny\n"`, `NoMatchingPatternError`, `NoMethodError` for `to_sym`, `ArgumentError: Not supported 1`).

- [ ] **Step 3: Implement**

`Sink` reads its source exactly once per write: a private `each_row` iterates `source` a single time, takes the column order from the first item's `Record#header_values`, yields the header row first when `headers` is not `false` (the given names when it is an Array, the first item's names when `true`; a positional first item is consumed as the header row only when `headers` is `true`), then yields every item's `Record#values_at(*columns)`. `write`/`to_s` push `each_row` into `::CSV` with only `col_sep:` (no `headers:`/`write_headers:` options); `to_table` builds the table from the first row as headers and the rest as rows. Validation of the first row (non-text names → `Mila::CSV::Error` with the message above; no fields → `Mila::CSV::Error`) happens in `each_row`. `Sink.for` raises `ArgumentError` for any `headers` other than `true`, `false` or an Array.

`Record#values` and `#header_values` raise `Mila::CSV::Error` with the message above (`item.inspect`, `item.class`).

Move `Setup::ArrayMethods` to `lib/mila/csv/array_methods.rb` as `Mila::CSV::ArrayMethods`; `Setup` prepends it, and `Refinements::Enumerable` does `refine(::Array) { import_methods ArrayMethods }`. Update every doc example touched, including the `**options` notes in `enumerable_methods.rb`.

- [ ] **Step 4: Run the full suite**

Run: `bundle exec rake`
Expected: 0 failures, no offenses, RBS valid.

- [ ] **Step 5: Commit** — `Write every CSV item once and under its own column`

---

### Task 2: Shell returns stdout and fails as a Mila error

Closes: stderr mixed into output (breaks Keepa parsing), raw `Errno::ENOENT`, message without command or status, blank status after a signal, `Shell::ShellExitError` stutter, Keepa `Client` leaking a Shell error.

**Files:**
- Modify: `lib/mila/shell.rb`, `sig/lib/mila/shell.rbs`, `lib/mila/keepa/client.rb`, `README.md` (Shell section)
- Test: `test/mila/shell_test.rb`, `test/mila/keepa/client_test.rb`

**Interfaces:**
- Produces: `Mila::Shell::CommandError < Mila::Error` (replaces `ShellExitError`) with readers `command -> String` and `status -> Process::Status | nil`.
- Produces: `Mila::Shell.capture(cmd, *args, stdin_data: "") -> String` returning stdout only.
- Produces: `Mila::Keepa::Client#fetch_product_response(asin)` raises `Mila::Keepa::Error` (with the `CommandError` as `cause`) when `keepaclient` fails.

- [ ] **Step 1: Write the failing tests** in `test/mila/shell_test.rb` (replace `test_self_capture_includes_stderr` and any `ShellExitError` references)

```ruby
def test_self_capture_leaves_out_stderr
  assert_equal "ok\n", Shell.capture("sh", "-c", "echo warn >&2; echo ok")
end

def test_self_capture_names_the_command_and_its_stderr
  assert_equal "sh -c echo boom >&2; exit 3 exited with status 3: boom",
               error_from { Shell.capture("sh", "-c", "echo boom >&2; exit 3") }.message
end

def test_self_capture_names_a_command_that_prints_nothing
  assert_equal "false exited with status 1", error_from { Shell.capture("false") }.message
end

def test_self_capture_names_the_signal_that_killed_the_command
  assert_equal "sh -c kill -9 $$ was killed by signal 9", error_from { Shell.capture("sh", "-c", "kill -9 $$") }.message
end

def test_self_capture_raises_command_error_for_a_missing_command
  assert_kind_of Shell::CommandError, error_from { Shell.capture("no-such-command-mila") }
end

def test_self_capture_names_a_missing_command
  assert_equal "no-such-command-mila could not be run: No such file or directory - no-such-command-mila",
               error_from { Shell.capture("no-such-command-mila") }.message
end
```

In `test/mila/keepa/client_test.rb`, drop the test that stubs the private `shellout` and add:

```ruby
def test_fetch_product_response_raises_keepa_error_when_keepaclient_fails
  failure = Mila::Shell::CommandError.new("keepaclient exited with status 1")

  Client.new.stub(:capture, ->(*) { raise failure }) do
    assert_kind_of Mila::Keepa::Error, error_from { Client.new.fetch_product_response("B0") }
  end
end
```

(Stub on the instance that is called: build the client once, stub it, call it.)

- [ ] **Step 2: Run them and see them fail**

Run: `bundle exec ruby -Itest test/mila/shell_test.rb && bundle exec ruby -Itest test/mila/keepa/client_test.rb`
Expected: FAIL (`uninitialized constant Mila::Shell::CommandError`, `"warn\nok\n"`).

- [ ] **Step 3: Implement** with `Open3.capture3`; wrap `SystemCallError` from the spawn in `CommandError` ("`<cmd line>` could not be run: `<message>`"); failure message is "`<cmd line>` exited with status N" or "`<cmd line>` was killed by signal N", followed by ": `<stderr stripped>`" when stderr is not empty. `Client#fetch_product_response` rescues `Shell::CommandError` and raises `Keepa::Error` with its message. Update shell.rb docs and README to the new behaviour.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Return stdout from Shell.capture and raise CommandError for every failure`

---

### Task 3: Keepa reports bad answers as Keepa errors

Closes: missing `products`/invalid JSON raising `ArgumentError`, `"error": null` raising a blank error, product without `csv` crashing, wrong-length history giving `missing keyword: :value`, stale `Keepa::Error` and `Keepa::CSV` docs.

**Files:**
- Modify: `lib/mila/keepa/response.rb`, `lib/mila/keepa/csv.rb`, `lib/mila/keepa/history.rb`, `lib/mila/keepa/error.rb`
- Test: `test/mila/keepa/response_test.rb`, `test/mila/keepa/csv_test.rb`, `test/mila/keepa/history_test.rb`

**Interfaces:**
- Produces: `Response.parse(string)` raises `ArgumentError` only when `string` is not a String; every other bad answer raises `Keepa::Error`.
- Produces: `Keepa::CSV.from_keepa(nil)` returns empty histories.
- Produces: `History.from_keepa(row, type: Double)` raises `Keepa::Error` when `row.size` is not a multiple of `type.slice_size`.

- [ ] **Step 1: Write the failing tests**

`response_test.rb`:

```ruby
def test_self_parse_raises_keepa_error_without_products
  assert_equal "Keepa answered without products: {\"tokensLeft\":0}",
               error_from { Response.parse('{"tokensLeft":0}') }.message
end

def test_self_parse_raises_keepa_error_for_invalid_json
  assert_kind_of Mila::Keepa::Error, error_from { Response.parse("not json") }
end

def test_self_parse_ignores_a_null_error
  assert_equal [], Response.parse('{"error":null,"products":[]}').products
end
```

`csv_test.rb`:

```ruby
def test_self_from_keepa_of_nil_has_empty_histories
  assert_equal [], CSV.from_keepa(nil).amazon.to_a
end
```

`history_test.rb`:

```ruby
def test_self_from_keepa_names_a_row_of_the_wrong_length
  assert_equal "Keepa history of 3 numbers does not divide into records of 2",
               error_from { History.from_keepa([8_373_840, 1999, 8_373_900]) }.message
end
```

Update the existing `parse("{}")` / `parse("not json")` tests that expect `ArgumentError`.

- [ ] **Step 2: Run them and see them fail**

Run: `bundle exec ruby -Itest -e 'Dir["test/mila/keepa/*_test.rb"].each { require_relative it }'`
Expected: FAIL (`ArgumentError: Failed to parse string`, `Mila::Keepa::Error: ` blank, `NoMethodError` on nil, `missing keyword: :value`).

- [ ] **Step 3: Implement.** Invalid JSON message: `"Keepa answered with invalid JSON: #{string[0, 100]}"`. A present-but-nil `error` is treated as absent. `Keepa::CSV.from_keepa` reads `Array(arr)[index]`. Fix `error.rb`'s doc (it raises for errors, missing products and invalid JSON; `#product` raises when the count is not 1) and `csv.rb`'s top example (use a literal array as on its line 31).

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Raise Keepa::Error for every answer Keepa gets wrong`

---

### Task 4: Fixtures read the open file and name what they fail on

Closes: `FileProxy` delegating `read`/`each_line`/`size` to `Pathname`, JSON errors not naming the fixture, `.json.gz` returned as text, `format: :hash` meaning JSON, unclear error when included before `configure`, stale FileProxy doc.

**Files:**
- Modify: `lib/mila/testing/fixtures/file_proxy.rb`, `lib/mila/testing/fixtures.rb`, `sig/lib/mila/testing/fixtures.rbs`, `sig/lib/mila/testing/fixtures/file_proxy.rbs`
- Create: `test/support/fixtures/order.json.gz` (gzip of `{"id": 1}`), `test/support/fixtures/broken.json` (`{"id":`)
- Test: `test/mila/testing/fixtures/file_proxy_test.rb`, `test/mila/testing/fixtures_test.rb`

**Interfaces:**
- Produces: `FileProxy` delegates only `extname`, `basename`, `dirname` to `pathname`; everything else goes to the open `File`.
- Produces: `load_fixture(name, format: :auto)` with formats `:auto`, `:string`, `:json` (replaces `:hash`); `.gz` decompresses and then reads by the inner extension.

- [ ] **Step 1: Write the failing tests**

`test/mila/testing/fixtures/file_proxy_test.rb`:

```ruby
def test_read_continues_through_the_open_file
  assert_equal ["{\n ", " \"pe"], with_fixture("json_1.json") { [it.read(3), it.read(4)] }
end
```

`test/mila/testing/fixtures_test.rb` (also create `test/support/fixtures/order.txt` holding `{"id": 1}`):

```ruby
def test_load_fixture_reads_gzipped_json_as_json
  assert_equal({ id: 1 }, load_fixture("order.json.gz"))
end

def test_load_fixture_names_a_fixture_that_is_not_json
  assert_match(/\Abroken\.json: /, error_from { load_fixture("broken.json") }.message)
end

def test_load_fixture_reads_any_file_as_json
  assert_equal({ id: 1 }, load_fixture("order.txt", format: :json))
end

def test_including_fixtures_before_configuring_names_the_missing_setting
  message = Mila::Testing.stub(:configuration, Configuration.new) do
    error_from { Class.new { include Mila::Testing::Fixtures } }.message
  end

  assert_equal "configure Mila::Testing with a root_dir before including Mila::Testing::Fixtures", message
end
```

Rename any `format: :hash` test to `:json`.

- [ ] **Step 2: Run them and see them fail**

Run: `bundle exec ruby -Itest -e 'Dir["test/mila/testing/**/*_test.rb"].each { require_relative it }'`
Expected: FAIL.

- [ ] **Step 3: Implement.** In `FileProxy`, replace the computed delegator list with `def_delegators :pathname, :extname, :basename, :dirname`. Rescue `JSON::ParserError` in the JSON readers and re-raise `JSON::ParserError` with `"#{name}: #{message}"` (for `.jsonl`, `"#{name}:#{line_number}: #{message}"`). The gzip reader decompresses and dispatches on `File.extname(File.basename(name, ".gz"))`. Rewrite the FileProxy doc: "an open fixture file that also answers `extname`, `basename` and `dirname`".

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Read fixtures through the open file and name the fixture that fails`

---

### Task 5: Configuring twice includes each helper once

Closes: `apply` re-including helpers on every `configure` (changes snapshot fixture directories), duplicate helpers.

**Files:**
- Modify: `lib/mila/testing/configuration.rb`
- Test: `test/mila/testing/configuration_test.rb`, `test/mila/testing_test.rb`

**Interfaces:**
- Produces: `Configuration#include_helper(name)` ignores a name already given; `#apply` includes only helpers it has not applied before.

- [ ] **Step 1: Write the failing tests**

```ruby
def configured_tests
  tests = Class.new
  configuration = Configuration.new.tap do
    it.root_dir = "/a"
    it.include_helper :fixtures
    it.include_helper :fixtures
  end
  Mila::Testing.stub(:configuration, configuration) do
    configuration.stub(:tests, tests) do
      configuration.apply
      configuration.fixtures_dir = "/elsewhere"
      configuration.apply
    end
  end
  tests
end

def test_apply_includes_a_helper_once
  assert_equal 1, configured_tests.ancestors.count { it.instance_methods(false) == [:fixtures_dir] }
end

def test_apply_keeps_the_fixture_directory_of_an_earlier_include
  assert_equal Pathname("/a/support/fixtures"), configured_tests.new.fixtures_dir
end
```

Remove `testing_test.rb:31` (depends on the global test_helper configuration; `configuration_test.rb:85` covers it) and change `configuration_test.rb:93` to assert on the effect of `apply`, not its return value.

- [ ] **Step 2: Run them and see them fail** — `bundle exec ruby -Itest test/mila/testing/configuration_test.rb`

- [ ] **Step 3: Implement** with an `@applied` list beside `@helpers`.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Include each test helper once however often Testing is configured`

---

### Task 6: MockRefutation without minitest/mock or minitest/spec

Closes: `NameError` when included before `minitest/mock`; README and rdoc implying `_(mock).wont_verify` in `Minitest::Test`.

**Files:**
- Modify: `lib/mila/minitest/mock_refutation.rb`, `README.md` (MockRefutation section)
- Test: `test/mila/minitest/mock_refutation_test.rb`

- [ ] **Step 1: Write the failing test.** Edit the subprocess script at `mock_refutation_test.rb:23-32` so it requires only `minitest` (not `minitest/mock`) before including `Mila::Minitest::MockRefutation`, and asserts the process exits successfully.

- [ ] **Step 2: Run it and see it fail** — `bundle exec ruby -Itest test/mila/minitest/mock_refutation_test.rb` — Expected: `uninitialized constant Minitest::Expectations`.

- [ ] **Step 3: Implement** with `return unless defined?(::Minitest::Expectations)`. Docs: README says "In `Minitest::Spec` tests, with `minitest/spec` loaded before the include, it is also `_(mock).wont_verify`"; in the rdoc, move `_(mock).wont_verify` above `mock.call`.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Include MockRefutation before minitest/mock is loaded`

---

### Task 7: Lockable refuses declarations that would lock nothing

Closes: misspelled `on:` creating a non-locking method, misspelled attribute leaving the real writer open, public mutable `writer_locks`, two default trigger names, rule-2 name `own_method?`, untested raising lock method and `dup`/`clone`, missing Backstop return example.

**Files:**
- Modify: `lib/mila/concerns/lockable.rb`, `sig/lib/mila/concerns/lockable.rbs`, `README.md` (Lockable section)
- Test: `test/mila/concerns/lockable_test.rb`

**Interfaces:**
- Produces: `lock_writer(attribute, on: :lock_writers!, message:)` and `lock_writers(*attributes, on: :lock_writers!, message:)` — one default trigger, `lock_writers!`.
- Produces: `Backstop` is included only for the default `on:`. A custom `on:` must be defined by the class or an ancestor; calling it otherwise raises `NoMethodError`.
- Produces: `lock_writers` raises `ArgumentError, "Cannot lock total=: Order defines no such writer"` when an attribute has no writer at declaration.
- Produces: `writer_locks -> Hash[Symbol, Array[WriterLock]]` is frozen (arrays too); the class mutates a private store. `own_method?` becomes private `defines_method?(name)`.

- [ ] **Step 1: Write the failing tests**

```ruby
def klass
  @klass ||= Class.new do
    include Mila::Lockable

    attr_accessor :total
  end
end

def locked_order
  klass.lock_writer :total
  klass.new.tap(&:lock_writers!)
end

def test_lock_writers_rejects_an_attribute_without_a_writer
  assert_equal "Cannot lock totl=: #{klass} defines no such writer",
               error_from { klass.lock_writers :totl, on: :ship! }.message
end

def test_a_custom_trigger_the_class_never_defines_is_not_callable
  klass.lock_writers :total, on: :ship!

  assert_kind_of NoMethodError, error_from { klass.new.ship! }
end

def test_writer_locks_cannot_be_changed_from_outside
  assert_predicate klass.writer_locks, :frozen?
end

def test_lock_writer_locks_on_lock_writers!
  assert_kind_of Mila::Lockable::LockedWriterError, error_from { locked_order.total = 1 }
end

def test_writers_stay_open_when_the_locking_method_raises
  klass.lock_writer :total, on: :finalize!
  klass.define_method(:finalize!) { raise "declined" }
  order = klass.new.tap { |o| error_from { o.finalize! } }

  assert_equal 5, (order.total = 5)
end

def test_dup_of_a_locked_object_is_unlocked
  assert_equal 5, (locked_order.dup.total = 5)
end

def test_clone_of_a_locked_object_stays_locked
  assert_kind_of Mila::Lockable::LockedWriterError, error_from { locked_order.clone.total = 5 }
end
```

Update tests and doc examples that rely on a custom `on:` without a method (`lockable.rb:171` example, `writer_locks` example) or on `lock_writer!`.

- [ ] **Step 2: Run them and see them fail** — `bundle exec ruby -Itest test/mila/concerns/lockable_test.rb`

- [ ] **Step 3: Implement.** Add the `order.lock_writers! # => order` example for the Backstop return value.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green (including `lockable_inherited_method_test.rb`).

- [ ] **Step 5: Commit** — `Refuse Lockable declarations that would lock nothing`

---

### Task 8: Retryable rejects what it cannot run and says why it retries

Closes: dangling `retries` ignored, endless enumerator hanging, retry failures thrown away, two-phase mutable `RetrySpecification`, duplicate validation, `valid_for_test?` naming, `max_attempts`/`max_retry_count` duplication, inaccurate "every retry starts from" doc, `retryable_test.rb:175` duplicating `:196`.

**Files:**
- Modify: `lib/mila/minitest/retryable.rb`, `lib/mila/minitest/retryable/retry.rb`, `lib/mila/minitest/retryable/retry_specification.rb`, `sig/lib/mila/minitest/retryable.rbs`, `sig/lib/mila/minitest/retryable/{retry,retry_specification}.rbs`
- Test: `test/mila/minitest/retryable_test.rb`, `test/mila/minitest/retryable/retry_test.rb`, `test/mila/minitest/retryable/retry_specification_test.rb`

**Interfaces:**
- Produces: `RetrySpecification = Data.define(:method_name, :max_retry_count)` with `#applies_to?(test) -> bool`. `pending?`, `finalize`, `validate!` and `valid?` are removed.
- Produces: `ClassMethods#retries(enum)` raises `ArgumentError, "retries needs an Enumerator of known, finite size, not #{enum.inspect}"` unless `enum.is_a?(Enumerator)` and `enum.size` is a finite Integer; it stores `enum.size` as the pending count.
- Produces: `ClassMethods#find_retry_specification(test)` raises `ArgumentError, "retries must precede a test, but #{self} ends with one that precedes nothing"` while a `retries` is still pending.
- Produces: the retry log line `"#{class}##{name} failed: #{first failure message}. Retrying. Attempt n of m"`.

- [ ] **Step 1: Write the failing tests**

```ruby
def test_retries_rejects_an_endless_enumerator
  assert_equal "retries needs an Enumerator of known, finite size, not #{loop.inspect}",
               error_from { test_class.retries loop }.message
end

def test_a_trailing_retries_fails_the_first_test_that_looks_it_up
  test_class.retries 2.times

  assert_kind_of ArgumentError, error_from { test_class.new("test_x").retry_specification }
end

def test_retry_log_names_the_failure
  assert_output(/Flaky#test_once failed: boom\. Retrying\. Attempt 1 of 2/) { flaky.new("test_once").run }
end

def test_applies_to_its_test
  assert RetrySpecification.new(method_name: :test_refund, max_retry_count: 3).applies_to?(test_named("test_refund"))
end
```

Fix `retryable_test.rb:175` to exercise a dangling `retries 3.times`. Delete the tests of the removed `RetrySpecification` methods.

- [ ] **Step 2: Run them and see them fail** — `bundle exec ruby -Itest -e 'Dir["test/mila/minitest/**/*_test.rb"].each { require_relative it }'`

- [ ] **Step 3: Implement.** `method_added` builds the finished `RetrySpecification.new(method_name:, max_retry_count:)`. `Retry` uses `max_retry_count` throughout. Rewrite the `checkpoint` doc to say retries remove the instance variables set since the checkpoint.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Reject retries Retryable cannot run and log why a test is retried`

---

### Task 9: Benchmark prints what its docs show

Closes: header on the column line, timings printed twice, label never printed, one method with two return types, `ips` timing the recording wrapper, backtrace filter hiding mila frames, cryptic `r` alias.

**Files:**
- Modify: `lib/mila/benchmark.rb`, `lib/mila/benchmark/reporter_proxy.rb`, `sig/lib/mila/benchmark.rbs`, `sig/lib/mila/benchmark/reporter_proxy.rbs`, `README.md` (Benchmark section)
- Test: `test/mila/benchmark_test.rb`, `test/mila/benchmark/reporter_proxy_test.rb`

**Interfaces:**
- Produces: `Mila::Benchmark.benchmark(label = "benchmark") { } -> block result` (prints `label` then the timing); `Mila::Benchmark.compare { |x| x.report(...) } -> Array` (new public method; `benchmark` no longer takes a block argument); `Mila::Benchmark.ips(...)` unchanged.
- Produces: `ReporterProxy.new(reporter, results: nil)`; `report` wraps the block only when `results` is given; no `r` alias.

- [ ] **Step 1: Write the failing tests**

```ruby
def test_benchmark_prints_its_label
  assert_output(/^sum\s/) { Mila::Benchmark.benchmark("sum") { 1 } }
end

def test_compare_prints_the_header_on_its_own_line
  assert_output(/\ABenchmarking .+:\d+\n\s+user/) { Mila::Benchmark.compare { it.report("a") { 1 } } }
end

def test_compare_prints_each_timing_once
  out, = capture_io { Mila::Benchmark.compare { it.report("a") { 1 } } }

  assert_equal 3, out.lines.count
end

def test_compare_returns_the_results
  results = nil
  capture_io do
    results = Mila::Benchmark.compare do |x|
      x.report { 1 }
      x.report { 2 }
    end
  end

  assert_equal [1, 2], results
end

def test_report_keeps_mila_frames_outside_the_proxy
  error = error_from { ReporterProxy.new(reporter, results: []).report { Mila::CSV::Record.new(nil).values } }

  assert(error.backtrace.any? { it.include?("lib/mila/csv/record.rb") })
end
```

The three lines are the header, the column line and one trial.

- [ ] **Step 2: Run them and see them fail** — `bundle exec ruby -Itest -e 'Dir["test/mila/benchmark*_test.rb", "test/mila/benchmark/*_test.rb"].each { require_relative it }'`

- [ ] **Step 3: Implement.** Header with `puts`; call `::Benchmark.bm` without wrapping it in `puts`; print the label with `Tms#format("%n" + ::Benchmark::FORMAT)` on a Tms built with the label. The backtrace filter rejects only frames from `reporter_proxy.rb` and `benchmark.rb`.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Print benchmark labels and timings once and split compare from benchmark`

---

### Task 10: V8Session keeps to one body

Closes: `context` letting callers bypass the one-body rule, startup-warning race, `JS::Body::Inline` (mutable three-level wrapper of a string with file-sounding `open`/`load`).

**Files:**
- Modify: `lib/mila/racer/v8_session.rb`, `sig/lib/mila/racer/v8_session.rbs`, `README.md` (Racer section)
- Delete: `lib/mila/racer/js/body/inline.rb`, `sig/lib/mila/racer/js/body/inline.rbs`, `test/mila/racer/js/body/inline_test.rb`
- Test: `test/mila/racer/v8_session_test.rb`

**Interfaces:**
- Produces: `V8Session#eval_inline { source } -> result` and `#call(function_name, *args)`; `context` is private; the session keeps its source as a frozen String.

- [ ] **Step 1: Change the tests** that call `session.context` to go through `eval_inline`/`call`; add:

```ruby
def test_context_is_private
  assert_includes V8Session.private_instance_methods, :context
end
```

- [ ] **Step 2: Run it and see it fail** — `bundle exec ruby -Itest test/mila/racer/v8_session_test.rb`

- [ ] **Step 3: Implement.** Set `Thread.current.report_on_exception = false` as the first statement inside the thread block. Remove the `JS` namespace and `Inline`.

- [ ] **Step 4: Run** `bundle exec rake` (includes the Zeitwerk eager-load test) — Expected: all green.

- [ ] **Step 5: Commit** — `Keep V8Session to one body and drop JS::Body::Inline`

---

### Task 11: Small fixes

Closes: non-numeric input coerced by `increment_version` and `at_kts`, unused `pstore` dependency, dead collapse line in `test_helper.rb`, `Mila::LOADER.eager_load # => nil` doc, untested `Fixtures.included` before configure (covered in Task 4), `client_test` stub of a private method (Task 2), `csv_test.rb:44` and `response_test.rb:74` fixture-describing tests, `response_test.rb:26` weak `assert_kind_of`.

**Files:**
- Modify: `lib/mila/ext/string_methods.rb`, `lib/mila/ext/keepa/time_methods.rb`, `lib/mila/ext/keepa/datetime_methods.rb`, `mila.gemspec`, `test/test_helper.rb`, `lib/mila.rb`
- Test: `test/mila/refinements/string_test.rb`, `test/mila/refinements/keepa_test.rb`, `test/mila/keepa/csv_test.rb`, `test/mila/keepa/response_test.rb`

- [ ] **Step 1: Write the failing tests**

```ruby
def test_increment_version_rejects_a_non_numeric_last_component
  assert_kind_of ArgumentError, error_from { "1.2.beta".increment_version }
end

def test_at_kts_rejects_nil
  assert_kind_of TypeError, error_from { Time.at_kts(nil) }
end

def test_at_kts_rejects_text
  assert_kind_of ArgumentError, error_from { Time.at_kts("x") }
end
```

Delete `csv_test.rb:44` and `response_test.rb:74`; change `response_test.rb:26` to assert the fixture's actual value.

- [ ] **Step 2: Run them and see them fail** — `bundle exec ruby -Itest -e 'Dir["test/mila/refinements/*_test.rb"].each { require_relative it }'`

- [ ] **Step 3: Implement** with `Integer(...)`. Remove `pstore` from the gemspec (run `bundle install`), the `collapse` line from `test_helper.rb`, and the `# => nil` from the `eager_load` example.

- [ ] **Step 4: Run** `bundle exec rake` — Expected: all green.

- [ ] **Step 5: Commit** — `Reject non-numeric versions and Keepa timestamps and drop dead setup`

---

### Task 12: Rename the Keepa types after what they hold

Closes: rule 5 `Keepa::Helper`; `Keepa::CSV` (holds histories, hides `Mila::CSV`); `Double`/`Triple` (name the arity); `aux_value`; `MAPPING`'s constant `type` column; `new` member shadowing a constructor name.

**Files:**
- Rename: `lib/mila/keepa/helper.rb` → `epoch.rb`, `csv.rb` → `product_history.rb`, `double.rb` → `sample.rb`, `triple.rb` → `shipped_sample.rb`, and the matching `sig/` and `test/` files
- Modify: `lib/mila/keepa/{history,timestamped}.rb`, `lib/mila/ext/keepa/{time,datetime}_methods.rb`, `README.md`

**Interfaces:**
- Produces: `Mila::Keepa::Epoch` with `UNIX_MINUTE = 21_564_000`, `Epoch.to_kts(timelike)`, `Epoch.at_kts(kts)`. The `Mila::Keepa` module doc moves to a `lib/mila/keepa.rb`.
- Produces: `Mila::Keepa::Sample = Data.define(:kts, :value)`; `Mila::Keepa::ShippedSample = Data.define(:kts, :value, :shipping)`; both `slice_size`.
- Produces: `Mila::Keepa::ProductHistory = Data.define(:amazon, :new_offer, :used_offer, :sales_rank)`; `SERIES = { amazon: 0, new_offer: 1, used_offer: 2, sales_rank: 3 }`; `ProductHistory.from_keepa(arr)`.
- Produces: `History.from_keepa(row, type: Sample)`.

- [ ] **Step 1: Move the files with `git mv`** and rename constants, members and references (`grep -rn "Helper\|Keepa::CSV\|Double\|Triple\|aux_value\|MAPPING" lib sig test README.md`).
- [ ] **Step 2: Run** `bundle exec rake` — Expected: all green; `test/zeitwerk_test.rb` eager loads the new names.
- [ ] **Step 3: Commit** — `Name the Keepa types after what they hold`

---

### Task 13: Rename the CSV writer and make core patching explicit

Closes: `Sink` (it is read from, not written to) and its third name `to_csv_stream`; `with_delim` disagreeing with `col_sep`; `Setup` patching every Enumerable when the constant is merely referenced.

**Files:**
- Rename: `lib/mila/csv/sink.rb` → `document.rb`, with `sig/` and `test/` files
- Delete: `lib/mila/csv/setup.rb`, `sig/lib/mila/csv/setup.rbs`
- Modify: `lib/mila/csv/enumerable_methods.rb`, `lib/mila/csv.rb` (create if absent, for the `Mila::CSV` module doc and the method below), `README.md`, `test/mila/csv/setup_test.rb` → `test/mila/csv/core_extension_test.rb`

**Interfaces:**
- Produces: `Mila::CSV::Document` (everything Task 1 gave `Sink`), `#with_col_sep(char)` replacing `with_delim`.
- Produces: `EnumerableMethods#to_csv_document(headers: true, col_sep: ",")` replacing `to_csv_stream`.
- Produces: `Mila::CSV.extend_core!` prepends `EnumerableMethods` to `::Enumerable` and `ArrayMethods` to `::Array`, once; nothing is patched until it is called.

- [ ] **Step 1: Write the failing test** in `core_extension_test.rb` (run it in a subprocess, as the existing Setup test does, so the patch does not leak):

```ruby
def test_referencing_mila_csv_leaves_enumerables_unpatched
  assert_equal "false", run_ruby("Mila::CSV::ArrayMethods; print [{ a: 1 }].respond_to?(:to_csv_document)")
end
```

`run_ruby` is the subprocess helper already in `setup_test.rb`. Port its other tests to start with `Mila::CSV.extend_core!;` in place of `Mila::CSV::Setup;`.

- [ ] **Step 2: Run it and see it fail**, then rename with `git mv`, implement `extend_core!`, and update references (`grep -rn "Sink\|to_csv_stream\|with_delim\|Setup" lib sig test README.md`).
- [ ] **Step 3: Run** `bundle exec rake` — Expected: all green.
- [ ] **Step 4: Commit** — `Rename Sink to Document and patch core classes only on request`

---

### Task 14: Rename the testing helpers

Closes: rule 4 `Fixtures`; vague `Support`, not registered as a helper; `root_dir` that is really the test directory.

**Files:**
- Rename: `lib/mila/testing/fixtures.rb` → `fixture.rb`, `lib/mila/testing/fixtures/` → `fixture/`, `lib/mila/testing/support.rb` → `subject.rb`, with `sig/` and `test/` files
- Modify: `lib/mila/testing/configuration.rb`, `lib/mila/testing.rb`, `test/test_helper.rb`, `README.md`

**Interfaces:**
- Produces: `Mila::Testing::Fixture` (helper name `:fixture`), `Mila::Testing::Fixture::FileProxy`, `Mila::Testing::Subject` (helper name `:subject`; `HELPERS = { fixture: Fixture, subject: Subject }`).
- Produces: `Configuration#test_dir` / `#test_dir=` replacing `root_dir`; error message `"test_dir is not configured"` and the Task 4 message reworded to `test_dir` and `Fixture`.

- [ ] **Step 1: Write the failing test**

```ruby
def test_include_helper_knows_subject
  assert_equal [:fixture, :subject], Configuration::HELPERS.keys
end
```

- [ ] **Step 2: Run it and see it fail**, then rename with `git mv` and update references (`grep -rn "Fixtures\|Support\b\|root_dir\|:fixtures" lib sig test README.md`; leave the test-only `::Support` namespace in `test/support` alone).
- [ ] **Step 3: Run** `bundle exec rake` — Expected: all green.
- [ ] **Step 4: Commit** — `Name the testing helpers in the singular and the test directory test_dir`

---

### Task 15: Re-review

- [ ] **Step 1:** Run `/pr-review-toolkit:review-pr` on `master...reboot` and compare its findings with this plan's list.
- [ ] **Step 2:** Push and confirm CI on PR #2 is green: `gh pr checks 2`.
