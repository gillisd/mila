# Requiring this file adds every core extension of mila, everywhere.
#
# ```
# require "mila/core_extension/all"
#
# [{ name: "David" }].each.pluck(:name) # => ["David"]
# "price_history".camelize              # => "PriceHistory"
# [{ id: 1 }].to_csv                    # => "id\n1\n"
# ```

require_relative "csv"
require_relative "enumerable"
require_relative "hash"
require_relative "json"
require_relative "keepa"
require_relative "pathname"
require_relative "string"
