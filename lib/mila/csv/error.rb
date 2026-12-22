module Mila
  module CSV
    # Raised when data cannot be written as CSV, or CSV cannot be read into records.
    #
    # ```
    # [{}].to_csv # => raises Mila::CSV::Error, "first item {} has no fields to use as columns"
    #
    # "a,a\n1,2\n".each_csv_record.to_a
    # # => raises Mila::CSV::Error, "the header names :a more than once; read with headers: false to keep every field"
    #
    # Mila::CSV::Error.superclass # => Mila::Error
    # ```
    #
    class Error < Mila::Error
    end
  end
end
