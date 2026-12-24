require "csv"

module Mila
  module CSV
    # OutputMethods are the methods that `using Mila::Refinements::CSV` and `require "mila/core_extension/csv"` add
    # to collections, hashes, structs and data objects. A collection writes each item as a row; a hash, a struct
    # or a data object writes itself as one.
    #
    # ```
    # using Mila::Refinements::CSV
    #
    # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
    # { id: 1, total: 20 }.to_csv                         # => "id,total\n1,20\n"
    # ```
    #
    module OutputMethods
      # Returns the Document for the collection or record, which can be written more than one way. Each write
      # reads the collection again.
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

      # Writes the collection to `io` as CSV and returns `io`, taking the same options as #to_csv.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # io = StringIO.new
      # orders.write_csv(io)
      # io.string # => "id,total\n1,20\n2,35\n"
      #
      # File.open("orders.csv", "w") { orders.write_csv(it, headers: [:total]) }
      # ```
      def write_csv(io, **)
        to_csv_document(**).write(io)
      end

      # Returns the collection as a CSV string. The first item decides the columns, and `headers` picks them.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # orders.to_csv                        # => "id,total\n1,20\n2,35\n"
      # orders.to_csv(headers: false)        # => "1,20\n2,35\n"
      # orders.to_csv(headers: [:total])     # => "total\n20\n35\n"
      # orders.to_csv(headers: [:total, :id]) # => "total,id\n20,1\n35,2\n"
      # orders.to_csv(col_sep: ";")          # => "id;total\n1;20\n2;35\n"
      #
      # { id: 1, buyer: { name: "Ada" } }.to_csv # => "id,buyer.name\n1,Ada\n"
      # { id: 1, tags: ["new", "paid"] }.to_csv  # => "id,tags\n1,\"[\"\"new\"\",\"\"paid\"\"]\"\n"
      #
      # [[1, 20], [2, 35]].to_csv                        # => "1,20\n2,35\n"
      # [[1, 20], [2, 35]].to_csv(headers: [:id, :total]) # => "id,total\n1,20\n2,35\n"
      # [1, 20].to_csv                                   # => "1,20\n"
      #
      # [{ id: 1 }, { id: 2, total: 35 }].to_csv
      # # => raises Mila::CSV::Error,
      # #    "item {id: 2, total: 35} has fields [:total] that the first item has no column for"
      #
      # Point = Struct.new(:x, :y)
      #
      # [Point.new(1, 2)].to_csv # => "x,y\n1,2\n"
      # ```
      def to_csv(**)
        to_csv_document(**).to_s
      end

      # Returns the collection as a string of tab separated values, taking any other `CSV` option.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # orders.to_tsv                                 # => "id\ttotal\n1\t20\n2\t35\n"
      # orders.to_tsv(headers: false)                 # => "1\t20\n2\t35\n"
      # orders.to_tsv(force_quotes: true).lines.first # => "\"id\"\t\"total\"\n"
      # ```
      def to_tsv(**)
        to_csv(col_sep: "\t", **)
      end

      # Returns the collection as a `CSV::Table`.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      # table = orders.to_csv_table
      #
      # table.headers # => [:id, :total]
      # table[:total] # => [20, 35]
      # table.to_a    # => [[:id, :total], [1, 20], [2, 35]]
      #
      # orders.to_csv_table(headers: false).to_a # => [[:id, :total], [1, 20], [2, 35]]
      # ```
      def to_csv_table(**)
        to_csv_document(**).to_table
      end
    end
  end
end
