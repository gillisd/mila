module Mila
  # CSV writes collections of hashes, arrays, structs, data objects or CSV rows as CSV.
  #
  # ```
  # using Mila::CSV::Refinements::Enumerable
  #
  # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
  # ```
  #
  module CSV
    # EnumerableMethods turns a collection of hashes, arrays, structs, data objects or CSV rows
    # into CSV. The methods are added by `using Mila::CSV::Refinements::Enumerable`.
    #
    # ```
    # using Mila::CSV::Refinements::Enumerable
    #
    # [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv # => "id,total\n1,20\n2,35\n"
    # ```
    #
    module EnumerableMethods
      # Writes the collection to `io` as CSV.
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
      #
      # See #to_csv for the options.
      def write_csv(io, headers: true, **options)
        to_csv_stream(headers:, **options)
          .write(io)
      end

      # Returns the collection as a CSV string.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # orders.to_csv                             # => "id,total\n1,20\n2,35\n"
      # orders.to_csv(headers: false)             # => "1,20\n2,35\n"
      # orders.to_csv(headers: [:order, :amount]) # => "order,amount\n1,20\n2,35\n"
      # orders.to_csv(col_sep: ";")               # => "id;total\n1;20\n2;35\n"
      # ```
      #
      # The first array of a collection of arrays is the header row.
      #
      # ```
      # [[:id, :total], [1, 20], [2, 35]].to_csv  # => "id,total\n1,20\n2,35\n"
      # [[1, 20], [2, 35]].to_csv(headers: false) # => "1,20\n2,35\n"
      # ```
      #
      # Structs and data objects use their members as headers.
      #
      # ```
      # Point = Struct.new(:x, :y)
      #
      # [Point.new(1, 2)].to_csv # => "x,y\n1,2\n"
      # ```
      def to_csv(headers: true, **options)
        to_csv_stream(headers:, **options)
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
      def to_tsv(headers: true, **options)
        to_csv_stream(headers:, **options)
          .with_delim("\t")
          .to_s
      end

      # Returns the collection as a `CSV::Table`.
      #
      # ```
      # table = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_table
      #
      # table.headers # => [:id, :total]
      # table[:total] # => [20, 35]
      # table.to_a    # => [[:id, :total], [1, 20], [2, 35]]
      # ```
      def to_csv_table(headers: true, **options)
        to_csv_stream(headers:, **options)
          .to_table
      end

      # Returns the Sink for the collection, which can be written more than one way.
      #
      # ```
      # stream = [{ id: 1, total: 20 }, { id: 2, total: 35 }].to_csv_stream
      #
      # stream.header_values        # => [:id, :total]
      # stream.to_s                 # => "id,total\n1,20\n2,35\n"
      # stream.with_delim("|").to_s # => "id|total\n1|20\n2|35\n"
      # ```
      def to_csv_stream(headers: true, **options)
        Sink.for(self, headers:, **options)
      end
    end
  end
end
