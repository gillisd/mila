# Requiring this file adds Mila::CoreExtension::EnumerableMethods to every enumerable, everywhere, as
# `using Mila::Refinements::Enumerable` does in one file.
#
# ```
# require "mila/core_extension/enumerable"
#
# [{ name: "David" }].each.pluck(:name) # => ["David"]
# ```

require_relative "../../mila"

Enumerable.prepend Mila::CoreExtension::EnumerableMethods
