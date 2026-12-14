# Requiring this file adds Mila::CoreExtension::HashMethods to every hash, everywhere, as
# `using Mila::Refinements::Hash` does in one file.
#
# ```
# require "mila/core_extension/hash"
#
# { a: { b: 1 } }.deep_stringify_keys # => {"a" => {"b" => 1}}
# ```

require_relative "../../mila"

Hash.prepend Mila::CoreExtension::HashMethods
