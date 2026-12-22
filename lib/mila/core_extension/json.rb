# Requiring this file adds Mila::CoreExtension::JSONMethods to `JSON`, everywhere, as
# `using Mila::Refinements::JSON` does in one file.
#
# ```
# require "mila/core_extension/json"
#
# JSON.parse_symbolized('{"id": 1}') # => {id: 1}
# ```

require "json"
require_relative "../../mila"

JSON.singleton_class.prepend Mila::CoreExtension::JSONMethods
