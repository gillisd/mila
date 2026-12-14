module Mila
  module CSV
    # HeaderOption checks the `headers:` option that Document and Input take.
    #
    # ```
    # Mila::CSV::HeaderOption.verify([:id, :total]) # => nil
    # Mila::CSV::HeaderOption.verify(nil)           # => raises ArgumentError
    # ```
    #
    module HeaderOption # :nodoc:
      # Raises ArgumentError unless `headers` is true, false or an Array of Strings or Symbols.
      def self.verify(headers)
        unless headers in true | false | Array
          raise ArgumentError, "headers must be true, false or an Array, not #{headers.inspect}"
        end
        return unless headers.is_a?(Array) && !headers.all? { it in String | Symbol }

        raise ArgumentError, "headers must name columns with Strings or Symbols, not #{headers.inspect}"
      end
    end
    private_constant :HeaderOption
  end
end
