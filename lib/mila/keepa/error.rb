module Mila
  module Keepa
    # Raised when Keepa answers with an error, or with something other than the one product asked for.
    #
    # ```
    # begin
    #   Mila::Keepa::Response.parse('{"error":{"message":"Unknown ASIN"}}')
    # rescue Mila::Keepa::Error => e
    #   e.message # => "Unknown ASIN"
    # end
    #
    # Mila::Keepa::Error.superclass # => Mila::Error
    # ```
    #
    class Error < Mila::Error
    end
  end
end
