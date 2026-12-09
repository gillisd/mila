# Mila

libgrabbag

## Installation

Install the gem and add to the application's Gemfile by executing:

    $ bundle add mila

If bundler is not being used to manage dependencies, install the gem by executing:

    $ gem install mila

## Usage

Everything is autoloaded, so `require "mila"` is all that is needed. Core extensions are refinements and only
apply where they are activated with `using`.

### CSV

```ruby
using Mila::CSV::Refinements::Enumerable

orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]

orders.to_csv                    # => "id,total\n1,20\n2,35\n"
orders.to_tsv(headers: false)    # => "1\t20\n2\t35\n"
orders.to_csv_table              # => #<CSV::Table>
orders.write_csv($stdout, headers: [:order, :amount])
```

Hashes, arrays, structs, data objects and CSV rows can all be written. Call `Mila::CSV.extend_core!` to add the
same methods to every enumerable without `using`.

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
before its writer is defined raises `ArgumentError`, and so does the first `new` of a class whose `on:`
names a method it never defines:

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

Only stdout is returned. A command that cannot be run, or exits unsuccessfully, raises
`Mila::Shell::CommandError` naming the command and its status, followed by its stderr. Its `stdout` holds
what the command printed before it failed.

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

Mila::Benchmark.ips(name: "parsing", time: 3) do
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
Time.now.to_kts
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

  retries 3.times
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

| Refinement | Adds |
| --- | --- |
| `Mila::Refinements::String` | `camelize`, `underscore`, `dasherize`, `titleize`, `to_pathname`, `to_h`, `increment_version` |
| `Mila::Refinements::Pathname` | `Pathname#to_pathname`, `Pathname.home` |
| `Mila::Refinements::JSON` | `JSON.hparse`, which parses with symbolized names |
| `Mila::Refinements::Keepa` | `to_kts` and `at_kts` on `Time` and `DateTime` |

## Upgrading

Renamed or removed on this branch:

```ruby
Mila::Benchmark.benchmark("x") { |r| ... }  # => Mila::Benchmark.compare { |x| x.report("x") { ... } }
Mila::Racer::JS::Body::Inline               # removed; V8Session#context is private
Mila::Shell::ShellExitError                 # => Mila::Shell::CommandError
Mila::Shell.capture(...)                    # returns stdout only
Mila::CSV::Setup                            # => Mila::CSV.extend_core!
Mila::CSV::Sink                             # => Mila::CSV::Document
to_csv_stream                               # => to_csv_document
with_delim                                  # => with_col_sep
Mila::Keepa::Helper                         # => Mila::Keepa::Epoch
Mila::Keepa::CSV                            # => Mila::Keepa::ProductHistory
Mila::Keepa::Double                         # => Mila::Keepa::Sample
Mila::Keepa::Triple                         # => Mila::Keepa::ShippedSample
aux_value                                   # => shipping
new_offer, used_offer, sales_rank           # new members of Mila::Keepa::ProductHistory
Mila::Testing::Fixtures                     # => Mila::Testing::Fixture
Mila::Testing::Support                      # => Mila::Testing::Subject
root_dir                                    # => test_dir
include_helper :fixtures                    # => include_helper :fixture
load_fixture(name, format: :hash)           # => load_fixture(name, format: :json)
lock_writer / lock_writers                  # default on: is lock_writers! for both
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake` to run the tests, RuboCop and the RBS validation.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
