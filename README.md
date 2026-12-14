# Mila

libgrabbag

## Installation

Install the gem and add to the application's Gemfile by executing:

    $ bundle add mila

If bundler is not being used to manage dependencies, install the gem by executing:

    $ gem install mila

## Usage

Everything is autoloaded, so `require "mila"` is all that is needed. Core extensions apply only where they are
activated with `using`, or everywhere once their file under `mila/core_extension` is required, as with Active
Support's `core_ext`. `require "mila/core_extension/all"` adds them all.

### CSV

CSV that works like `to_json`: any hash or collection writes itself, and records stream in and out of any IO.

```ruby
require "mila/core_extension/csv"  # adds the methods everywhere, like Active Support's core_ext
using Mila::CSV::Refinements # or adds them only in this file

{ id: 1, total: 20 }.to_csv                    # => "id,total\n1,20\n"
{ id: 1, buyer: { name: "Ada" } }.to_csv       # => "id,buyer.name\n1,Ada\n"
[1, 20].to_csv                                 # => "1,20\n"

orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]

orders.to_csv                                  # => "id,total\n1,20\n2,35\n"
orders.to_tsv(headers: false)                  # => "1\t20\n2\t35\n"
orders.to_csv(headers: [:order, :amount])      # => "order,amount\n1,20\n2,35\n"
orders.to_csv_table.headers                    # => [:id, :total]
orders.write_csv($stdout)

"id,total\n1,20\n".each_csv_record.to_a        # => [{id: "1", total: "20"}]
Pathname("orders.csv").each_csv_record.first   # => {id: "1", total: "20"}
```

Records stream lazily, one at a time, so a pipeline handles CSV the way mlr or gawk do:

```ruby
$stdin.each_csv_record
      .select { it[:total].to_i > 10 }
      .map { it.merge(tax: it[:total].to_i / 10) }
      .write_csv($stdout)
```

```sh
tail -f orders.csv | ruby -rmila/core_extension/csv -e '$stdout.sync = true; $stdin.each_csv_record.map { it.merge(seen: true) }.write_csv($stdout)'
```

Hashes, arrays, structs, data objects and CSV rows can all be written. In a Gemfile, `gem "mila", require:
"mila/core_extension/csv"` adds the methods everywhere. Output to a pipe is buffered, as in mlr; `$stdout.sync = true`
writes each row as soon as it is made.

### Lockable

```ruby
class Order
  include Mila::Lockable

  attr_accessor :total, :note

  lock_writer :total
  lock_writer :note, on: :ship!

  def ship! = "shipped"
end

order = Order.new
order.total = 20
order.lock_writers! # => order
order.total = 35    # raises Mila::Lockable::LockedWriterError
order.ship!         # => "shipped"
order.note = "Late" # raises Mila::Lockable::LockedWriterError
```

`lock_writers!` is provided; a custom `on:` names a method the class defines. Locking an attribute
before its writer is defined raises `ArgumentError`, and so does building an instance (`new`, or `[]` for a
Struct or Data class) of a class whose `on:` names a method it never defines:

```ruby
class Shipment
  include Mila::Lockable

  attr_accessor :total

  lock_writer :total, on: :finalise!

  def finalize! = "final"
end

Shipment.new # raises ArgumentError: Shipment locks writers on finalise!, which Shipment never defines
```

### Shell

```ruby
Mila::Shell.capture("git", "rev-parse", "HEAD") # => "3db2d77...\n"
Mila::Shell.capture("wc", "-l", stdin_data: text)
```

Only stdout is returned. A command that exits unsuccessfully raises `Mila::Shell::CommandError` naming the
command and its status, followed by its stderr, and its `stdout` and `stderr` hold what the command
printed. A command that cannot be run raises it naming the command and why.

### Benchmark

```ruby
Mila::Benchmark.benchmark("parse") { JSON.parse(json) }
# parse  0.000052   0.000003   0.000055 (  0.000051)

Mila::Benchmark.compare do |x|
  x.report("json") { JSON.parse(json) }
  x.report("v8") { session.call(:parse, json) }
end
# Benchmarking example.rb:4
#           user     system      total        real
# json  0.000052   0.000003   0.000055 (  0.000051)
# v8    0.000210   0.000012   0.000222 (  0.000230)

Mila::Benchmark.compare_ips(name: "parsing", time: 3) do
  it.report("json") { JSON.parse(json) }
  it.report("v8") { session.call(:parse, json) }
end
```

### Keepa

```ruby
using Mila::Refinements::Keepa

response = Mila::Keepa::Client.new.fetch_product_response("B0GSJ5HZCR")
history = Mila::Keepa::ProductHistory.from_keepa(response.product.csv)

history.amazon.map(&:value)
history.sales_rank.first.timestamp
Time.now.to_keepa_minute
```

`Mila::Keepa::Client` needs the `keepaclient` command line tool.

### Racer

```ruby
session = Mila::Racer::V8Session.new
session.eval_inline { "function add(a, b) { return a + b }" }
session.call(:add, 1, 2) # => 3
```

Needs the `mini_racer` gem, which mila does not depend on.

### Retryable tests

```ruby
class CheckoutTest < Minitest::Test
  include Mila::Minitest::Retryable

  retry_up_to 3
  def test_flaky_integration
    # ...
  end
end
```

A failing test is run again until it passes or its retries are used up, in which case the failures of the first
run are reported.

### Mock refutation

```ruby
class CheckoutTest < Minitest::Test
  include Mila::Minitest::MockRefutation

  def test_declined_card_is_not_charged
    gateway = Minitest::Mock.new
    gateway.expect(:charge, true, [20])

    Checkout.new(gateway).pay(20, card: declined_card)

    refute_mock gateway
  end
end
```

`refute_mock` is the counterpart of `assert_mock`: it fails when every expectation of the mock was met. In `Minitest::Spec` tests, with `minitest/spec` loaded before the include, it is also `_(mock).wont_verify`.

### Test support

```ruby
# test/test_helper.rb or spec/spec_helper.rb
Mila::Testing.configure do |c|
  c.test_dir = __dir__
  c.fixtures_dir = c.test_dir / "data" # defaults to support/fixtures under test_dir
  c.framework = :minitest              # or :rspec
  c.include_helper :fixture
end

class ImportTest < Minitest::Test
  def test_import
    payload = load_fixture("orders.json")
    # ...
  end
end
```

Without `include_helper :fixture`, include `Mila::Testing::Fixture` in the tests that need it. A class that
includes it keeps its own copy of the configured directory. Gzip is inflated first; then JSON and JSON lines
are parsed, based on the file extension or on `format:`. `include_helper :subject` is for Minitest only and
raises `ArgumentError` under `:rspec`, which has its own `subject`.

### Refinements

| Refinement | Everywhere | Adds |
| --- | --- | --- |
| `Mila::Refinements::String` | `mila/core_extension/string` | `camelize`, `underscore`, `dasherize`, `titleize`, `to_pathname`, `parse_json`, `increment_version` |
| `Mila::Refinements::Hash` | `mila/core_extension/hash` | Active Support's `symbolize_keys`, `stringify_keys`, `deep_merge`, `deep_dup`, `reverse_merge`, `deep_transform_keys` and `deep_transform_values` families, plus `deep_traverse`, `underscore_keys` and `camelize_keys` |
| `Mila::Refinements::Enumerable` | `mila/core_extension/enumerable` | `pluck`, on arrays, hashes, sets, enumerators and anything else that is `Enumerable` |
| `Mila::Refinements::Pathname` | `mila/core_extension/pathname` | `Pathname#to_pathname`, `Pathname.home` |
| `Mila::Refinements::JSON` | `mila/core_extension/json` | `JSON.parse_symbolized`, which parses with symbolized names |
| `Mila::Refinements::Keepa` | `mila/core_extension/time` | `to_keepa_minute` and `at_keepa_minute` on `Time` and `DateTime` |
| `Mila::CSV::Refinements` | `mila/core_extension/csv` | `to_csv`, `to_tsv`, `write_csv`, `to_csv_table` on collections |

```ruby
using Mila::Refinements::Hash
using Mila::Refinements::Enumerable

payload = { "userInfo" => { "firstName" => "Rob" } }.deep_underscore_keys.deep_symbolize_keys
# => {user_info: {first_name: "Rob"}}

payload.deep_merge(user_info: { age: 28 })        # => {user_info: {first_name: "Rob", age: 28}}
payload.deep_camelize_keys(first_letter: :lower)  # => {userInfo: {firstName: "Rob"}}
payload.deep_traverse.map { |_, _, path, _| path } # => [[:user_info], [:user_info, :first_name]]

[{ id: 1, name: "Rob" }, { id: 2, name: "Ann" }].pluck(:id)        # => [1, 2]
[{ id: 1, name: "Rob" }, { id: 2, name: "Ann" }].pluck(:id, :name) # => [[1, "Rob"], [2, "Ann"]]
```

`String#camelize`, `camelize_keys` and their siblings default to upper camel case; pass `first_letter: :lower` for
lower camel case.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake` to run the tests, RuboCop and the RBS validation.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
