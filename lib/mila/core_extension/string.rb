# Requiring this file adds Mila::CoreExtension::StringMethods to every string, everywhere, as
# `using Mila::Refinements::String` does in one file.
#
# ```
# require "mila/core_extension/string"
#
# "price_history".camelize # => "PriceHistory"
# ```

require_relative "../../mila"

String.prepend Mila::CoreExtension::StringMethods
