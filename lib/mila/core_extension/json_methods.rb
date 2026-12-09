require "json"

module Mila
  module CoreExtension
    # JSONMethods are the methods that `using Mila::Refinements::JSON` adds to `JSON`.
    #
    # ```
    # using Mila::Refinements::JSON
    #
    # JSON.parse_symbolized('{"id": 1}') # => {id: 1}
    # ```
    #
    module JSONMethods
      # Parses a JSON string with symbols as keys.
      #
      # ```
      # JSON.parse_symbolized('{"id": 1, "name": "mila"}') # => {id: 1, name: "mila"}
      # JSON.parse_symbolized('[{"id": 1}]')               # => [{id: 1}]
      # JSON.parse_symbolized("[[1]]", max_nesting: 1)     # => raises JSON::NestingError
      # ```
      def parse_symbolized(source, **options)
        ::JSON.parse(source, **options, symbolize_names: true)
      end
    end
  end
end
