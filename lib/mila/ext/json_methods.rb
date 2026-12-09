require "json"

module Mila
  module Ext
    # JSONMethods are the methods that `using Mila::Refinements::JSON` adds to `JSON`.
    #
    # ```
    # using Mila::Refinements::JSON
    #
    # JSON.hparse('{"id": 1}') # => {id: 1}
    # ```
    #
    module JSONMethods
      # Parses a JSON string with symbols as keys.
      #
      # ```
      # JSON.hparse('{"id": 1, "name": "mila"}') # => {id: 1, name: "mila"}
      # JSON.hparse('[{"id": 1}]')               # => [{id: 1}]
      # JSON.hparse("[[1]]", max_nesting: 1)     # => raises JSON::NestingError
      # ```
      def hparse(source, **options)
        ::JSON.parse(source, **options, symbolize_names: true)
      end
    end
  end
end
