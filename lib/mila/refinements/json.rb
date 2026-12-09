require "json"

module Mila
  module Refinements
    # Adds `JSON.parse_symbolized` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::JSON
    #
    # JSON.parse_symbolized('{"id": 1, "name": "mila"}') # => {id: 1, name: "mila"}
    # ```
    #
    # See Mila::CoreExtension::JSONMethods.
    module JSON
      refine ::JSON.singleton_class do
        import_methods CoreExtension::JSONMethods
      end
    end
  end
end
