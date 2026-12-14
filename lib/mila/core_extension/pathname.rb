# Requiring this file adds Mila::CoreExtension::PathnameMethods to `Pathname`, everywhere, as
# `using Mila::Refinements::Pathname` does in one file.
#
# ```
# require "mila/core_extension/pathname"
#
# Pathname.home == Pathname(Dir.home) # => true
# ```

require_relative "../../mila"

Pathname.prepend Mila::CoreExtension::PathnameMethods::InstanceMethods
Pathname.singleton_class.prepend Mila::CoreExtension::PathnameMethods::ClassMethods
