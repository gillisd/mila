module Mila
  module CSV
    # HashMethods make a hash one CSV record, for `using Mila::CSV::Refinements` and
    # `require "mila/core_ext/csv"`, on top of EnumerableMethods.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # { id: 1, total: 20 }.to_csv # => "id,total\n1,20\n"
    # ```
    #
    module HashMethods
      # Returns the Document for the hash as its one record, so every CSV method of EnumerableMethods writes
      # the hash as one row.
      #
      # ```
      # { id: 1, total: 20 }.to_csv_document.to_s             # => "id,total\n1,20\n"
      # { id: 1, total: 20 }.to_csv(headers: false)           # => "1,20\n"
      # { id: 1, total: 20 }.to_tsv                           # => "id\ttotal\n1\t20\n"
      # { id: 1 }.to_csv_table.to_a                           # => [[:id], [1]]
      # {}.to_csv # => raises Mila::CSV::Error, "first item {} has no fields to use as columns"
      # ```
      def to_csv_document(headers: true, **options)
        Document.for([self], headers:, **options)
      end
    end
  end
end
