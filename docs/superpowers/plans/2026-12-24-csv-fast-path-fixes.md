# CSV Fast Path Follow-up Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close what PR #7 left open: make the suite itself enforce that the fast path writes what the slow path writes, narrow a lint exclusion that is too broad, and get CI to run on stacked pull requests.

**Architecture:** The fast path is right exactly when one statement holds: whenever `Schema#values_of(object)` returns values, they are the cells `Item` would pick for the first record's columns, and the object has no field without a column. A new test checks that statement over a hand-written table of awkward records and over a few thousand seeded random ones, so no seam into `Layout` is needed. The other two tasks are configuration.

**Tech Stack:** Ruby 4.0, Minitest, rubocop with the house config, GitHub Actions.

**Spec:** none on disk. The source is the whole-branch review of `csv-fast-path` and the rulings reported with PR #7 on 2026-12-24, restated here:

- The four families the reviewer found (a struct or data object with its own `to_h`, members called `class` or `members`, keys that are `==` but not `eql?`) are already fixed and pinned, in commit df35546. Nothing in this plan redoes them.
- Open: "identical for every input" is enforced only by those pinned cases. The reviewer's 143-case table and 20,000-case fuzz were run by hand from a scratch directory and are not in the repository.
- Open: `Lint/StructNewOverride` is excluded for all of `test/mila/csv`, though only two files need it.
- Open: PR #7 has no CI run, because the workflow only runs for pull requests into `main` or `master` and #7 targets `csv-simplify`.
- Open: the fixes in df35546 were not looked at by the reviewer.
- Left as it is, by design: a single hash instance given its own singleton `to_h` is written from its keys and values. A hash subclass with its own `to_h` is read field by field.

## Global Constraints

- Branch `csv-fast-path`, worktree `/workspace/mila_wts/csv-fast-path` (PR #7). Commit after every task and push.
- No change to `lib/`. If a new test fails, that is a finding: stop, write the failing input into the commit message of a fix made test-first, and only then go on.
- House rules from `CLAUDE.md`: no comments in tests; one assertion per test; a method that takes arguments is not named as a bare noun; at most one positional argument; class names do not end in S, er or or.
- Test-only code lives in `test/support` (loaded by Zeitwerk under `Support`), not in `lib/`.
- No inline `rubocop:disable`; exceptions go in `.rubocop.yml` with a one-line reason.
- No attribution lines in commits.
- `bundle exec rake` passes after every task: tests, rubocop with no offenses, `rbs:validate`.

## Review Focus

1. The agreement test passes without proving anything, because the fast path never fires for the sampled records. Pinned in Task 1 by `test_sampled_records_take_the_fast_path`.
2. The agreement test cannot fail. Pinned in Task 1 by three mutations of `schema.rb`, each of which has to turn a named test red before being reverted.
3. Keys that are `==` but not `eql?` (`1` and `1.0`) are too rare for random sampling to hit. Pinned in Task 1 by rows of the hand-written table.
4. The narrowed lint exclusion misses a file that defines a struct with a member called `class` or `members`. Pinned in Task 2 by rubocop reporting no offenses.
5. CI runs twice for a pull request into `master` (once for the push, once for the pull request) after the trigger changes. Checked in Task 3 by reading the trigger, which keeps `push` limited to `main` and `master`.

---

### Task 1: Have the suite check that the fast path agrees with the slow path

**Files:**
- Create: `test/support/record_sample.rb`
- Create: `test/mila/csv/schema_agreement_test.rb`

**Interfaces:**
- Consumes: `Item.new(object)`, `Item#shape`, `Item#field_names`, `Item#pick_cells(names)`, `Item#find_extra_names(names)`, `Schema.new(first_item)`, `Schema#values_of(object)`; all private to `Mila::CSV` and reachable from a test class nested in `Mila::CSV`.
- Produces: `Support::RecordSample.new(seed:, size:)` with `#pairs`, an Array of `[first, object]` where `first` is always a record that `Item.new` accepts.

- [ ] **Step 1: Write `Support::RecordSample` in `test/support/record_sample.rb`**

A class with `initialize(seed:, size:)` and `pairs`. It draws from `Random.new(seed)` only, so the same seed gives the same pairs. It defines its own record classes: two structs with members `a, b, c`, one more whose `to_h` is `super.compact`, and one data class with members `a, b, c`.

A record is one of:

- a hash with keys `[:a, :b, :c]`, or 1 to 3 keys sampled from `[:a, :b, :c, "a", "b", :d, nil, 1, 1.0, "a.b"]`;
- an instance of one of the three struct classes or of the data class;
- a `CSV::Row` with headers `["a", 1]` or `["a", 1.0]`.

A field value is a random integer three times out of four, and otherwise one of: `nil`, a string, `""`, a symbol, a float, `true`, `{}`, `[]`, `[1]`, `{ b: 1 }`, `Set[1]`, a struct, `1..2`, a data object.

For each pair, `first` is a record (drawn again when `Item.new` raises for it, as it does for a hash with keys `"a"` and `:a`), and `object` is, two times out of three, a record of the same shape as `first` with new values (the same keys in the same order for a hash, the same class otherwise, the same headers for a row), and otherwise any record.

- [ ] **Step 2: Write `test/mila/csv/schema_agreement_test.rb`**

Class `Mila::CSV::SchemaAgreementTest < ::Minitest::Test` with `parallelize_me!`. The statement under test, as a helper:

```ruby
def agree?(first, object:)
  first_item = Item.new(first)
  values = Schema.new(first_item).values_of(object)
  return true if values.nil?

  item = Item.new(object)
  names = first_item.field_names
  item.find_extra_names(names).empty? && item.pick_cells(names) == values
end
```

A constant `AWKWARD`, the hand-written table of `[first, object]` pairs. It holds at least these, each built from classes defined in the test (`Point = Struct.new(:x, :y)`, `Spot = Struct.new(:x, :y)`, `Pupil = Struct.new(:name, :class)`, `Team = Struct.new(:name, :members)`, `Compact` and `Sparse` with `to_h` as `super.compact`, `Shouting < Hash` with `to_h` as `super.transform_values(&:upcase)`):

| first | object |
|---|---|
| `{ 1 => "a" }` | `{ 1.0 => "b" }` |
| `{ 1 => "a", z: 1 }` | `{ 1r => "b", z: 2 }` |
| `{ [1] => "a" }` | `{ [1.0] => "b" }` |
| `::CSV::Row.new([1], ["a"])` | `::CSV::Row.new([1.0], ["b"])` |
| `{ "a" => 1 }` | `{ a: 2 }` |
| `{ a: 1, b: 2 }` | `{ b: 4, a: 3 }` |
| `{ a: 1 }` | `{ a: { b: 2 } }` |
| `{ a: 1 }` | `{ a: [2, 3] }` |
| `{ a: 1 }` | `{ a: 2..3 }` |
| `{ a: {} }` | `{ a: {} }` |
| `{ a: nil }` | `{ a: 1 }` |
| `Point.new(1, 2)` | `Spot.new(3, 4)` |
| `Point.new(1, 2)` | `Class.new(Point).new(3, 4)` |
| `Compact.new(1, 2)` | `Compact.new(nil, 3)` |
| `Sparse.new(1, 2)` | `Sparse.new(nil, 3)` |
| `Shouting.new.merge(a: "x")` | `Shouting.new.merge(a: "y")` |
| `Pupil.new("a", "3b")` | `Pupil.new("b", "4c")` |
| `Team.new("a", 3)` | `Team.new("b", 4)` |
| `Team.new("a", [1])` | `Team.new("b", [2])` |

Three tests, one assertion each:

```ruby
def sample
  @sample ||= Support::RecordSample.new(seed: 42, size: 5_000).pairs
end

def test_awkward_records_are_written_as_they_are_read_field_by_field
  differing = AWKWARD.reject { |first, object| agree?(first, object:) }

  assert_empty differing
end

def test_sampled_records_are_written_as_they_are_read_field_by_field
  differing = sample.reject { |first, object| agree?(first, object:) }

  assert_empty differing
end

def test_sampled_records_take_the_fast_path
  taken = sample.count { |first, object| Schema.new(Item.new(first)).values_of(object) }

  assert_operator taken, :>, 500
end
```

Name the intermediate `Item` in the last test if the house cop asks for it.

- [ ] **Step 3: Run the tests**

Run: `bundle exec ruby -Ilib:test test/mila/csv/schema_agreement_test.rb`
Expected: 3 runs, 3 assertions, 0 failures, 0 errors. A prototype of this check over 20,000 pairs on df35546 found no disagreement and took the fast path for 3,837 of them. A failure here is a real difference between the two paths: follow the rule in Global Constraints.

- [ ] **Step 4: Prove each test can fail**

Make each change below to `lib/mila/csv/schema.rb`, run the file as in Step 3, see the named test fail, and undo the change with `git checkout lib/mila/csv/schema.rb` before the next.

| Change | Test that has to fail |
|---|---|
| `object.keys.eql?(@names)` becomes `object.keys == @names` | `test_awkward_records_are_written_as_they_are_read_field_by_field` |
| `values.any?(::Enumerable) \|\| values.any?(::Data)` becomes `values.any?(::Hash)` | `test_sampled_records_are_written_as_they_are_read_field_by_field` |
| `BUILT_IN_RECORD_CLASSES.include?(owner)` becomes `true` | `test_awkward_records_are_written_as_they_are_read_field_by_field` |
| the body of `values_of` becomes `nil` | `test_sampled_records_take_the_fast_path` |

If a named test stays green, the table or the sample is missing an input: add it and repeat. Finish with `git status --short lib` printing nothing.

- [ ] **Step 5: Run the whole suite**

Run: `bundle exec rake`
Expected: 1026 tests, 0 failures, 0 errors; `no offenses detected`; exit 0.

- [ ] **Step 6: Commit and push**

```bash
git add test/support/record_sample.rb test/mila/csv/schema_agreement_test.rb
git commit -m "Check in the suite that the fast path writes what reading field by field writes"
git push
```

---

### Task 2: Exclude only the files that need it from `Lint/StructNewOverride`

**Files:**
- Modify: `.rubocop.yml` (the `Lint/StructNewOverride` block added in df35546)

**Interfaces:**
- Consumes: the test files of Task 1.
- Produces: nothing later tasks use.

- [ ] **Step 1: List the files that define a struct with a member called what a Struct method is**

Run: `bundle exec rubocop --only Lint/StructNewOverride --force-exclusion --config /dev/null test lib benchmark 2>/dev/null | grep -o "^[a-z/_]*\.rb" | sort -u`
Expected: `test/mila/csv/document_fast_path_test.rb`, `test/mila/csv/schema_test.rb` and `test/mila/csv/schema_agreement_test.rb`. If the command prints nothing because the cop is not on without the house config, comment the block out of `.rubocop.yml`, run `bundle exec rubocop --only Lint/StructNewOverride`, and restore it.

- [ ] **Step 2: Replace the glob with exactly those files**

In `.rubocop.yml`, the `Exclude` list of `Lint/StructNewOverride` names the files from Step 1 one by one in place of `"test/mila/csv/**/*"`. The reason line above the block stays.

- [ ] **Step 3: Run rubocop**

Run: `bundle exec rubocop`
Expected: `no offenses detected`.

- [ ] **Step 4: Commit and push**

```bash
git add .rubocop.yml
git commit -m "Exclude only the tests that need it from Lint/StructNewOverride"
git push
```

---

### Task 3: Run CI for every pull request

**Files:**
- Modify: `.github/workflows/*.yml` (the one workflow, named `CI`; its `on:` block)

**Interfaces:**
- Consumes: nothing.
- Produces: a check run on PR #7.

- [ ] **Step 1: Drop the branch filter from the `pull_request` trigger**

The `on:` block becomes:

```yaml
on:
  push:
    branches: [main, master]
  pull_request:
```

`push` stays limited to `main` and `master`, so a pull request into `master` still gets one run, not two.

- [ ] **Step 2: Commit and push**

```bash
git add .github/workflows
git commit -m "Run CI for every pull request, so that a stacked one is checked too"
git push
```

- [ ] **Step 3: See the check run on PR #7**

Run: `gh pr checks 7 --watch --interval 10`
Expected: `test (4.0.10)` passes. If no check appears, the workflow file on the pull request's base decides: say so in the PR, and expect the check once #6 is merged and #7 targets `master`.

---

### After the tasks

The final whole-branch review covers commit df35546 as well as this plan's commits, since those fixes have not been reviewed: give the reviewer the range from `csv-simplify` to `HEAD`.
