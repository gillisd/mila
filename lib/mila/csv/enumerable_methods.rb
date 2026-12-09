module Mila
  module CSV
    # EnumerableMethods are the methods that `using Mila::CSV::Refinements::Enumerable` adds to collections.
    #
    # ```
    # using Mila::CSV::Refinements::Enumerable
    #
    # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
    # ```
    #
    module EnumerableMethods
      # Writes the collection to `io` as CSV, taking the same options as #to_csv.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # io = StringIO.new
      # orders.write_csv(io)
      # io.string # => "id,total\n1,20\n2,35\n"
      #
      # File.open("orders.csv", "w") { orders.write_csv(it, headers: [:order, :amount]) }
      # ```
      def write_csv(io, headers: true, col_sep: ",")
        to_csv_document(headers:, col_sep:)
          .write(io)
      end

      # Returns the collection as a CSV string.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # orders.to_csv                             # => "id,total\n1,20\n2,35\n"
      # orders.to_csv(headers: false)             # => "1,20\n2,35\n"
      # orders.to_csv(headers: [:order, :amount]) # => "order,amount\n1,20\n2,35\n"
      # orders.to_csv(col_sep: ";")               # => "id;total\n1;20\n2;35\n"
      #
      # [[:id, :total], [1, 20], [2, 35]].to_csv  # => "id,total\n1,20\n2,35\n"
      # [[1, 20], [2, 35]].to_csv(headers: false) # => "1,20\n2,35\n"
      # [[1, 20], [2, 35]].to_csv
      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
      #
      # Point = Struct.new(:x, :y)
      #
      # [Point.new(1, 2)].to_csv # => "x,y\n1,2\n"
      # ```
      def to_csv(headers: true, col_sep: ",")
        to_csv_document(headers:, col_sep:)
          .to_s
      end

      # Returns the collection as a string of tab separated values.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # orders.to_tsv                 # => "id\ttotal\n1\t20\n2\t35\n"
      # orders.to_tsv(headers: false) # => "1\t20\n2\t35\n"
      # ```
      def to_tsv(headers: true)
        to_csv_document(headers:)
          .with_col_sep("\t")
          .to_s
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
      def to_csv_table(headers: true)
        to_csv_document(headers:)
          .to_table
      end

      # Returns the Document for the collection, which can be written more than one way. Each write, and
      # Document#header_values, reads the collection again: on a collection that can only be read once,
      # header_values takes the first item, and the next write loses it.
      #
      # ```
      # document = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_document
      #
      # document.to_s                   # => "id,total\n1,20\n2,35\n"
      # document.with_col_sep("|").to_s # => "id|total\n1|20\n2|35\n"
      # ```
      def to_csv_document(headers: true, col_sep: ",")
        Document.for(self, headers:, col_sep:)
      end
    end
  end
end
