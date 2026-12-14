# Requiring this file adds the Keepa time methods to `Time` and `DateTime`, everywhere, as
# `using Mila::Refinements::Keepa` does in one file.
#
# ```
# require "mila/core_extension/time"
#
# Time.at_keepa_minute(0).to_keepa_minute # => 0
# ```

require "date"
require_relative "../../mila"

Time.prepend Mila::CoreExtension::Keepa::TimeMethods::InstanceMethods
Time.singleton_class.prepend Mila::CoreExtension::Keepa::TimeMethods::ClassMethods
DateTime.prepend Mila::CoreExtension::Keepa::DateTimeMethods::InstanceMethods
DateTime.singleton_class.prepend Mila::CoreExtension::Keepa::DateTimeMethods::ClassMethods
