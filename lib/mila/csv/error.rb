module Mila
  module CSV
    # Raised when a collection cannot be written as CSV.
    #
    # ```
    # begin
    #   Mila::CSV::Document.for([{}]).to_s
    # rescue Mila::CSV::Error => e
    #   e.message # => "first item {} has no fields to use as headers"
    # end
    #
    # Mila::CSV::Error.superclass # => Mila::Error
    # ```
    #
    class Error < Mila::Error
    end
  end
end
