module Mila
  module CSV
    # RecordMethods make a hash, a struct or a data object one CSV record, for `using Mila::Refinements::CSV` and
    # `require "mila/core_extension/csv"`, on top of EnumerableMethods.
    #
    # ```
    # using Mila::Refinements::CSV
    #
    # { id: 1, total: 20 }.to_csv # => "id,total\n1,20\n"
    # ```
    #
    module RecordMethods
      # Returns the Document for the object as its one record, so every CSV method of EnumerableMethods writes
      # it as one row.
      #
      # ```
      # Point = Struct.new(:x, :y)
      # Size = Data.define(:width)
      #
      # { id: 1, total: 20 }.to_csv_document.to_s   # => "id,total\n1,20\n"
      # { id: 1, total: 20 }.to_csv(headers: false) # => "1,20\n"
      # { id: 1, total: 20 }.to_tsv                 # => "id\ttotal\n1\t20\n"
      # { id: 1 }.to_csv_table.to_a                 # => [[:id], [1]]
      # Point.new(1, 2).to_csv                      # => "x,y\n1,2\n"
      # Size.new(width: 3).to_csv                   # => "width\n3\n"
      # {}.to_csv # => raises Mila::CSV::Error, "first item {} has no fields to use as columns"
      # ```
      def to_csv_document(headers: true, **options)
        Document.for([self], headers:, **options)
      end
    end
  end
end
