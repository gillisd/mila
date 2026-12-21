module Mila
  module CSV
    # CollectionMethods make each item of a collection one CSV record, for `using Mila::Refinements::CSV` and
    # `require "mila/core_extension/csv"`, on top of OutputMethods.
    #
    # ```
    # using Mila::Refinements::CSV
    #
    # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
    # ```
    #
    module CollectionMethods
      # Returns the Document for the collection, which can be written more than one way. Each write reads the
      # collection again.
      #
      # ```
      # document = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_document
      #
      # document.to_s             # => "id,total\n1,20\n2,35\n"
      # document.column_names     # => [:id, :total]
      # document.to_table[:total] # => [20, 35]
      # ```
      def to_csv_document(**)
        Document.for(self, **)
      end
    end
  end
end
