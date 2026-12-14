module Mila
  module CSV
    # HeaderOption checks the `headers:` option that Document takes.
    module HeaderOption # :nodoc:
      # Raises ArgumentError unless `headers` is true, false or a non-empty Array of Strings or Symbols.
      def self.verify(headers)
        return if headers in true | false
        return if headers.is_a?(Array) && headers.any? && headers.all? { it in String | Symbol }

        raise ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not #{headers.inspect}"
      end
    end
    private_constant :HeaderOption
  end
end
