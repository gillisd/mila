module Mila
  module Keepa
    # Raised when Keepa's own answer reports an error.
    #
    # ```
    # Mila::Keepa::Response.parse('{"error":"Unknown ASIN"}') # => raises Mila::Keepa::ReportedError: Unknown ASIN
    # Mila::Keepa::Response.parse('{"error":""}')             # => raises Mila::Keepa::ReportedError
    #
    # Mila::Keepa::ReportedError.superclass # => Mila::Keepa::Error
    # ```
    #
    class ReportedError < Error
    end
  end
end
