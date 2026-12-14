require "csv"

module Mila
  module CSV
    # EnumerableMethods are the methods that `using Mila::Refinements::CSV` adds to collections.
    #
    # ```
    # using Mila::Refinements::CSV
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
      def write_csv(io, headers: true, **options)
        to_csv_document(headers:, **options)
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
      # Set[1, 20].to_csv                         # => "1,20\n"
      # [nil, { id: 1 }].to_csv
      # # => raises Mila::CSV::Error, "item {id: 1} is a record, but the first item, nil, is a value"
      # [[1, 20], [2, 35]].to_csv
      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
      #
      # Point = Struct.new(:x, :y)
      #
      # [Point.new(1, 2)].to_csv # => "x,y\n1,2\n"
      # ```
      def to_csv(headers: true, **options)
        to_csv_document(headers:, **options)
          .to_s
      end

      # Returns the collection as a string of tab separated values, taking any other `CSV` option.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # orders.to_tsv                 # => "id\ttotal\n1\t20\n2\t35\n"
      # orders.to_tsv(headers: false) # => "1\t20\n2\t35\n"
      # orders.to_tsv(force_quotes: true).lines.first # => "\"id\"\t\"total\"\n"
      # orders.to_tsv(col_sep: ",")   # => raises ArgumentError
      # ```
      def to_tsv(headers: true, **options)
        if options.key?(:col_sep)
          raise ArgumentError,
                "to_tsv separates columns with tabs; call to_csv(col_sep: #{options[:col_sep].inspect}) instead"
        end

        to_csv_document(headers:, **options)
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
      # Document#column_names, reads the collection again: on a collection that can only be read once,
      # column_names takes the first item, and the next write loses it.
      #
      # ```
      # document = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_document
      #
      # document.to_s                   # => "id,total\n1,20\n2,35\n"
      # document.with_col_sep("|").to_s # => "id|total\n1|20\n2|35\n"
      # ```
      def to_csv_document(headers: true, **options)
        Document.for(self, headers:, **options)
      end
    end
  end
end
