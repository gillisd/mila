module Mila
  module Keepa
    # Raised when Keepa answers with an error, without products or with invalid JSON, and when a response
    # holds anything but exactly one product.
    #
    # ```
    # begin
    #   Mila::Keepa::Response.parse('{"error":{"message":"Unknown ASIN"}}')
    # rescue Mila::Keepa::Error => e
    #   e.message # => "Unknown ASIN"
    # end
    #
    # Mila::Keepa::Response.parse("not json") # => raises Mila::Keepa::Error: Keepa answered with invalid JSON: not json
    # response_with_two_products.product       # => raises Mila::Keepa::Error: Expected only one product but found 2
    #
    # Mila::Keepa::Error.superclass # => Mila::Error
    # ```
    #
    class Error < Mila::Error
    end
  end
end
