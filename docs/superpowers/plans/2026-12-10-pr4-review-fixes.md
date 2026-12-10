# PR #4 Review Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Resolve the findings of the 2026-12-10 five-agent review of PR #4 (`master...core-methods`): structure-changing blocks, cyclic hashes, rule breaks in DeepWalk, the Inflection layering leak, missing argument checks, `deep_dup` key order, test gaps, and the stray doc and signature errors outside the hash code.

**Architecture:** First split `DeepWalk` into three modules with one job each (`Branch` for "a hash or array in the tree", `DeepWalk` for traversal, `DeepTransform` for the four key/value transforms), so the new guards have a home that stays under `Metrics/ModuleLength`. Then add the guards (cycles, mutation during the block, argument types) on top of that split, then the smaller fixes and tests.

**Tech Stack:** Ruby 4.0, Minitest 6, Zeitwerk, RBS (`rake rbs:validate`), RuboCop (house config).

**Spec:** The PR #4 review summary in the session of 2026-12-10 (no file). Each task names the finding it closes.

## Global Constraints

- `/workspace/mila_wts/mila/CLAUDE.md` rules are binding: naming first; methods with arguments are never bare nouns; at most one positional argument; no plural names and no names ending in -er/-or (exception classes ending in `Error` and the `*Methods` family are accepted); prefer delegation and layering; no leaky abstractions.
- Nothing may be added to `Hash` beyond `HashMethods`' public methods: no private helpers in `HashMethods` (they would be imported into the refinement). Helpers live in the modules under `lib/mila/core_extension/hash_methods/`.
- Tests: no comments, exactly one assertion per test, Minitest 6 (`assert_nil`, not `assert_same nil`). Use `Support::Rescue#error_from { }` to check an error message in one assertion.
- Misuse of the API raises `ArgumentError`; bad data raises a `Mila::Error` subclass.
- Docs are code examples with `# =>` results, minimal prose. Run every example you add or touch.
- RBS signatures cover public methods only: no private methods, `private_class_method` helpers or private constants.
- `cd /workspace/mila_wts/core-methods && bundle exec rake` (test, rubocop, rbs:validate) passes before every commit. The shell's cwd resets between calls, so prefix every command with that `cd`.
- New commits only, pushed after each task; no amending, rebasing or force-pushing. End every commit message with `Claude-Session: https://claude.ai/code/session_01NVL7FAgtewierK936rmhht`.

## Review Focus

1. A hash that contains itself, passed to any deep method, raises `HashMethods::CycleError` instead of `SystemStackError` (Task 2).
2. A block that adds or deletes entries during `deep_transform_keys!` / `deep_transform_values!` raises `ArgumentError`, and the method makes no change of its own (Task 3).
3. The same hash reached by two keys (`{ a: s, b: s }`) is not mistaken for a cycle (Task 2).
4. A hash subclass with a default proc keeps both through `deep_merge` (Task 7).
5. `deep_dup` of a `compare_by_identity` hash still compares by identity (Task 6).

## Decisions taken without a finding to fix

Raised in review and deliberately left alone. Overrule any before execution.

- `pluck` keeps Ruby's own errors for elements that can't be indexed. `[5, 6].pluck(0)` returning bits is `Integer#[]`, not a bug. Same as Active Support.
- `Inflection.underscore` / `camelize` keep accepting any `_ToS` term.
- `deep_merge!` makes no all-or-nothing promise and stays as it is.
- `deep_traverse` keeps walking arrays by position; its docs already say so.
- The `_TransformableHash` / `_Mappable` self-type interfaces stay: `HashMethods : ::Hash` gives RBS recursive-ancestor errors.
- The four `block_given?` guards stay in `HashMethods`: each names its own method, and a shared private helper would leak into `Hash`.
- `DeepMerge.merge!` keeps its name. The helper modules stay nested in `HashMethods`, because `import_methods` copies only methods.
- `Lockable::ClassMethods#latched_hollow?` is protected, not private, so its signature stays.
- The stray `orders.csv` came from a reviewer running doc examples, not from the suite. No change.

---

### Task 1: Split DeepWalk into Branch, DeepWalk and DeepTransform

Closes: `holds?` taking two positional arguments (rule 3); `container?` as a bare noun (rule 2); DeepWalk having four jobs.

**Files:**
- Create: `lib/mila/core_extension/hash_methods/branch.rb`, `lib/mila/core_extension/hash_methods/deep_transform.rb`
- Modify: `lib/mila/core_extension/hash_methods/deep_walk.rb`, `lib/mila/core_extension/hash_methods.rb` (callers of `DeepWalk.transform_*`)
- Sig: create `sig/lib/mila/core_extension/hash_methods/{branch,deep_transform}.rbs`; trim `deep_walk.rbs`
- Test: create `test/mila/core_extension/hash_methods/branch_test.rb`

**Interfaces (produces):**
- `HashMethods::Branch` — a hash or array inside the tree. Public module functions:
  - `Branch.match?(object) -> bool` — true for any `::Hash` or `::Array` (was `DeepWalk.container?`).
  - `Branch.list_keys(object) -> Array` — hash keys, array indexes, `[]` for anything else.
  - `Branch.holds_key?(branch, key:) -> bool` — was `holds?(container, key)`.
  - `Branch.list_from(object) -> Array` — the object (if a branch) and every branch below it, parents first, each listed once per path as today (was `list_containers`).
- `HashMethods::DeepTransform` — `transform_keys(object, &)`, `transform_keys!(object, &)`, `transform_values(object, &)`, `transform_values!(object, &)`, moved unchanged from DeepWalk with their private helpers (`list_hashes`, `verify_unfrozen`, `rename_keys`, `copy_leaves`, `build_empty`).
- `HashMethods::DeepWalk` keeps `traverse(object, &)` and `enumerate(object)` (private `walk`).

- [ ] **Step 1: Write `branch_test.rb`** — `BranchTest` with one assertion each:
  - `Branch.match?({})` and `Branch.match?([])` are true; `Branch.match?(BasicObject.new)` is false.
  - `Branch.list_keys({ a: 1 }) == [:a]`, `Branch.list_keys([5, 6]) == [0, 1]`, `Branch.list_keys(1) == []`.
  - `Branch.holds_key?([5], key: 1)` is false; `Branch.holds_key?({ a: nil }, key: :a)` is true.
  - `Branch.list_from(1) == []`; with `inner = [1]`, `Branch.list_from({ a: inner }).last` is `inner` (`assert_same`).
- [ ] **Step 2: Run** `bundle exec ruby -Ilib -Itest test/mila/core_extension/hash_methods/branch_test.rb` — expect NameError for `Branch`.
- [ ] **Step 3: Create Branch and DeepTransform, trim DeepWalk, point HashMethods at `DeepTransform`.** No behaviour change. Doc each public method with a `# =>` example. Branch's methods are public, because DeepWalk and DeepTransform call them.
- [ ] **Step 4: Run** `bundle exec rake` — all green. `grep -rn "container?\|holds?(" lib` prints nothing.
- [ ] **Step 5: Commit** "Split DeepWalk into Branch, DeepWalk and DeepTransform".

### Task 2: Raise CycleError for a hash or array that contains itself

Closes: cycles overflowing the stack in every deep method.

**Files:**
- Create: `lib/mila/core_extension/hash_methods/cycle_error.rb`, `sig/lib/mila/core_extension/hash_methods/cycle_error.rbs`
- Modify: `branch.rb`, `deep_transform.rb`, `deep_walk.rb`, `deep_copy.rb`, `deep_merge.rb`, `hash_methods.rb` (module doc example)
- Test: create `test/mila/core_extension/hash_methods/cycle_test.rb`; add to `branch_test.rb`

**Interfaces:**
- Consumes: `Branch.list_keys`, `Branch.match?` (Task 1).
- Produces:
  - `class HashMethods::CycleError < Mila::Error`.
  - `Branch.verify_acyclic(object) -> void`. Depth-first over branches, tracking *ancestors* by identity, not everything visited, so shared branches pass. Raises `CycleError, "#{path.inspect} refers back to a hash or array that contains it"`, where `path` is the keys to the entry whose value is an ancestor.

- [ ] **Step 1: Write the tests** in `cycle_test.rb`, with `cyclic = {}; cyclic[:a] = cyclic` in `setup`, `using Mila::Refinements::Hash`, and one test per method. Each asserts `assert_raises(Mila::CoreExtension::HashMethods::CycleError)` for:
  - `deep_dup`
  - `deep_transform_keys(&:to_s)` and `deep_transform_keys!(&:to_s)`
  - `deep_transform_values(&:itself)` and `deep_transform_values!(&:itself)`
  - `deep_traverse { }` and `deep_traverse.to_a`
  - `deep_merge(cyclic)` and `{}.deep_merge(cyclic)`
  - `deep_symbolize_keys`

  Plus:
  - `error_from { cyclic.deep_dup }.message == "[:a] refers back to a hash or array that contains it"`.
  - `{ a: [cyclic_array] }`, where `cyclic_array = []; cyclic_array << cyclic_array`, raises from `deep_dup`.
  - The `deep_traverse` block never runs: `calls = 0`, rescue the error, then `assert_equal 0, calls`.
  - In `branch_test.rb`, the shared-branch case passes: `shared = { x: 1 }`, then `assert_nil Branch.verify_acyclic({ a: shared, b: [shared] })`.
- [ ] **Step 2: Run** `cycle_test.rb` — expect NameError for `CycleError`.
- [ ] **Step 3: Implement.**
  - `CycleError` gets a doc example showing `.superclass # => Mila::Error`, like `Mila::CSV::Error`.
  - Each public entry point calls `Branch.verify_acyclic` once, then does its work in a private recursive method, so the check does not repeat at every level:
    - `DeepTransform.transform_keys`, `transform_keys!`, `transform_values`, `transform_values!`
    - `DeepWalk.traverse` (and so `enumerate`)
    - `DeepCopy.copy`
    - `DeepMerge.merge!`, which checks both `hash` and `with:`.
  - Add one cyclic example to the `HashMethods` module doc: `hash = {}; hash[:self] = hash; hash.deep_dup # raises Mila::CoreExtension::HashMethods::CycleError`.
- [ ] **Step 4: Run** `bundle exec rake` — green.
- [ ] **Step 5: Commit** "Raise CycleError for a hash or array that contains itself".

### Task 3: Refuse a block that changes the hash during the bang transforms

Closes: `deep_transform_keys!` mismatching keys and values, and `deep_transform_values!` writing nils and keeping deletions, when the block mutates the structure.

**Files:**
- Modify: `deep_transform.rb`, `hash_methods.rb` (docs of `deep_transform_keys!`, `deep_transform_values!`)
- Test: `test/mila/core_extension/hash_methods/transform_keys_test.rb`, `transform_values_test.rb`

**Interfaces:**
- Consumes: `Branch.list_from` (Task 1).
- Produces two private DeepTransform helpers:
  - `capture_entries(object) -> Hash` maps each branch, by identity, to a copy of its entries: `to_a` for a hash, `dup` for an array.
  - `verify_untouched(entries_by_branch) -> void` raises `ArgumentError, "the block changed a hash or array it is transforming"` unless every branch has the same size and identical (`equal?`) keys and values.
- Order inside both bang methods: capture, then run the block for everything, then verify untouched, then verify unfrozen, then apply. `rename_keys` takes its values from the captured entries.

- [ ] **Step 1: Write the tests** (one assertion each).
  - Each of these raises `ArgumentError`:
    - `h = { a: 1, b: 2, c: 3 }; h.deep_transform_keys! { h.delete(:c) if it == :a; it.to_s }`
    - `h = { a: 1 }; h.deep_transform_keys! { h[:z] = 9; it.to_s }`
    - `h = { a: 1, b: 2 }; h.deep_transform_values! { h[:z] = 9; it }`
    - `h = { a: 1, b: 2 }; h.deep_transform_values! { h.delete(:b); it + 1 }`
    - `h = { a: [1, 2] }; h.deep_transform_values! { h[:a].pop; it }`
  - The method makes no change of its own. Run `h = { a: 1, b: 2 }; h.deep_transform_values! { h[:z] ||= 9; it + 1 }` and rescue the error. Then `assert_equal({ a: 1, b: 2, z: 9 }, h)`, because only the block's own change remains.
  - The message: `error_from { ... }.message == "the block changed a hash or array it is transforming"`.
- [ ] **Step 2: Run** both test files — the new tests fail.
- [ ] **Step 3: Implement** as in Interfaces. Doc line for both bang methods: "The block must not add or remove entries: if it does, the method raises ArgumentError and changes nothing itself."
- [ ] **Step 4: Run** `bundle exec rake` — green. Check that `DeepTransform` is under `Metrics/ModuleLength`.
- [ ] **Step 5: Commit** "Raise ArgumentError when a bang transform's block changes the hash".

### Task 4: Route first_letter checks through Key only

Closes: `HashMethods` reaching into `Inflection`, and `first_letter` being checked three times.

**Files:**
- Modify: `hash_methods.rb` (the four `camelize_keys` methods), `hash_methods/key.rb`
- Sig: `sig/lib/mila/core_extension/hash_methods/key.rbs`
- Test: `test/mila/core_extension/hash_methods/key_test.rb`

**Interfaces:** `Key.verify_first_letter(first_letter) -> void` delegates to `Inflection.verify_first_letter`. `HashMethods` calls only this method, keeping the check that runs before any key, so an empty hash still raises. `Key.camelize` drops its own check, because `Inflection.camelize` already does it.

- [ ] **Step 1: Write the test** — `Key.verify_first_letter(:middle)` raises `ArgumentError`.
- [ ] **Step 2: Run** `key_test.rb` — fails with NoMethodError.
- [ ] **Step 3: Implement.** Afterwards, `grep -n "Inflection" lib/mila/core_extension/hash_methods.rb` prints nothing.
- [ ] **Step 4: Run** `bundle exec rake` — green. The existing `{}.camelize_keys(first_letter: :middle)` tests still pass.
- [ ] **Step 5: Commit** "Check first_letter through Key instead of Inflection".

### Task 5: Raise ArgumentError for a merge with something that isn't a hash

Closes: `deep_merge(nil)` raising `TypeError` and `reverse_merge(nil)` raising `NoMethodError`.

**Files:** Modify `hash_methods.rb` (`deep_merge`, `deep_merge!`, `reverse_merge`, `reverse_merge!`). Test: `deep_merge_test.rb`, `reverse_merge_test.rb`.

- [ ] **Step 1: Write the tests.**
  - Each of the four methods called with `nil` raises `ArgumentError`, one test each.
  - `error_from { {}.deep_merge(nil) }.message == "deep_merge needs a hash, not nil"`.
- [ ] **Step 2: Run** — the tests fail.
- [ ] **Step 3: Implement.** Use a first-line guard in each method, in the style of the `block_given?` guards: `raise ArgumentError, "<name> needs a hash, not #{other.inspect}" unless other.is_a?(::Hash)`.
- [ ] **Step 4: Run** `bundle exec rake` — green.
- [ ] **Step 5: Commit** "Raise ArgumentError when deep_merge or reverse_merge gets something other than a hash".

### Task 6: Keep key order and identity comparison in deep_dup

Closes: `deep_dup` moving copied keys to the end.

**Files:** Modify `hash_methods/deep_copy.rb` (`copy_hash`). Test: `deep_dup_test.rb`.

- [ ] **Step 1: Write the tests.**
  - `{ [1] => 1, b: 2 }.deep_dup.keys == [[1], :b]`.
  - `{}.compare_by_identity.deep_dup.compare_by_identity?` is true.
- [ ] **Step 2: Run** — the order test fails.
- [ ] **Step 3: Implement.** `copy_hash` starts from `hash.dup.clear`, which keeps the class, default, default proc, instance variables and identity comparison. It then stores `copy_key(key) => copy(value)` in the original order.
- [ ] **Step 4: Run** `bundle exec rake` — green.
- [ ] **Step 5: Commit** "Keep key order in deep_dup".

### Task 7: Close the test gaps and correct the collision docs

Closes: the test-analyzer gaps rated 6 or higher, its weak tests, and the docs that don't say colliding keys lose data.

**Files:** tests under `test/mila/core_extension/hash_methods/` as named, `test/mila/core_extension/{hash_methods_test,enumerable_methods_test}.rb`, `hash_methods.rb` docs.

- [ ] **Step 1: Add the tests.** One assertion each, and each passes against the current code; any that fails is a bug, so stop and report it.
  - `transform_values_test.rb`:
    - `{ a: 1, b: [2].freeze }.deep_transform_values!(&:succ)` raises `FrozenError`, and after rescuing it `h[:a] == 1`.
    - A frozen root raises `FrozenError`.
    - A subclassed hash with instance variables keeps them through `deep_transform_values`.
  - `transform_keys_test.rb`:
    - With an unfrozen root and a frozen nested hash, the root's keys are still `[:a]` after rescuing the error.
    - `shared = { x: 1 }`; `{ a: shared, b: shared }.deep_transform_keys! { "#{it}!" }` leaves `shared.keys == ["x!"]`.
    - A default proc is kept by `deep_transform_keys`.
    - A nested subclassed hash keeps its class through `deep_transform_keys`.
  - `deep_dup_test.rb`:
    - A top-level subclass, an instance variable, a default and a default proc are each kept.
    - Replace the `keys.length == 1` check with `assert_equal [Integer], ...keys`.
    - For the mutable frozen key, `refute_same` the copied key against the original.
  - `deep_merge_test.rb`: a subclass and a default proc are each kept by `deep_merge`, and a nested subclassed hash keeps its class after a conflict.
  - `reverse_merge_test.rb:30`: `assert_same @options, @options.reverse_merge!(@defaults)`.
  - `deep_traverse_test.rb`:
    - Rewrite `skips_an_entry_the_block_removes` to assert the list of yielded keys directly.
    - Add a test that an array element replaced by a hash is walked.
- [ ] **Step 2: Remove and rename.** Delete the redundant `is_callable` test in `hash_methods_test.rb`. Rename the "lazy chain" test in `enumerable_methods_test.rb` to say what it covers (`each_slice`).
- [ ] **Step 3: Docs.**
  - On `symbolize_keys(!)`, `underscore_keys(!)` and `camelize_keys(!)`, plus the deep variants via one sentence in the module doc: "Where two keys convert to the same key, the later one wins", with the example `{ firstName: 1, first_name: 2 }.underscore_keys # => {first_name: 2}`.
  - On `deep_transform_keys!`: it keeps the hash's identity comparison.
- [ ] **Step 4: Run** `bundle exec rake` — green. Run the new doc examples.
- [ ] **Step 5: Commit** "Cover frozen arrays, shared and subclassed hashes, and document colliding keys".

### Task 8: Fix the doc and signature errors outside the hash code

Closes: the comment-analyzer findings in files this PR did not otherwise touch.

**Files:** `lib/mila/minitest/retryable/retry.rb`, `lib/mila/minitest/retryable.rb`, `lib/mila/csv/document.rb`, `README.md`, `lib/mila/testing/configuration.rb`, `sig/lib/mila/testing/fixture.rbs`, `sig/lib/mila/keepa/response.rbs`. Test: `test/mila/minitest/retryable/retry_test.rb`.

- [ ] **Step 1: Write the test.** A retried test that fails `assert_predicate` (whose message ends in `.`) prints `"to be success?. Retrying. Attempt 1 of"`, with no `..`.
- [ ] **Step 2: Run** — fails with `..`.
- [ ] **Step 3: Fix.**
  - `Retry#attempt` uses `message.delete_suffix(".")`.
  - Retry docs show the real form, `#<struct Charge n=1>`.
  - `document.rb:11` and `README.md:29`: replace the `#<CSV::Table>` inspect example with an example whose output is one line, such as `.to_s` or `.headers`, and paste its real output.
  - `configuration.rb` examples around lines 145 and 163–179 set `configuration.test_dir = "test"` before including `:fixture`.
  - `fixture.rbs`: `type format = :auto | :string | :json | :jsonl`.
  - `response.rbs`: `initialize` takes `**untyped` after `products:`.
- [ ] **Step 4: Run** `bundle exec rake` — green. Run each changed doc example.
- [ ] **Step 5: Commit** "Correct the retry message, CSV table examples and testing signatures".

## Finish

Push `core-methods`, then run one scoped review (code and errors) on the new commits before reporting.
