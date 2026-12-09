require "json"

module Mila
  module Refinements
    # Adds `JSON.hparse` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::JSON
    #
    # JSON.hparse('{"id": 1, "name": "mila"}') # => {id: 1, name: "mila"}
    # ```
    #
    # See Mila::Ext::JSONMethods.
    module JSON
      refine ::JSON.singleton_class do
        import_methods Ext::JSONMethods
      end
    end
  end
end
