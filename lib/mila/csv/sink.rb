module Mila
  module CSV
    # Sink writes a collection as CSV to a string, an IO or a `CSV::Table`.
    #
    # ```
    # sink = Mila::CSV::Sink.for([{ id: 1, total: 20 }, { id: 2, total: 35 }])
    #
    # sink.to_s     # => "id,total\n1,20\n2,35\n"
    # sink.to_table # => #<CSV::Table mode:col_or_row row_count:3>
    # sink.write($stdout)
    # ```
    #
    class Sink < Data.define(:enum, :headers, :header_values, :col_sep)
      # Returns a sink for `enum`.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # Mila::CSV::Sink.for(orders).to_s                             # => "id,total\n1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, headers: false).to_s             # => "1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, headers: [:order, :amount]).to_s # => "order,amount\n1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, col_sep: ";").to_s               # => "id;total\n1;20\n2;35\n"
      # Mila::CSV::Sink.for([]).to_s                                 # => ""
      # ```
      def self.for(enum, headers: true, col_sep: ",")
        sink = new(enum: enum.to_enum, headers: false, header_values: [], col_sep:)
        case headers
        in true then sink.with_headers
        in false then sink
        in Array then sink.with(headers: true, header_values: headers.map(&:to_sym))
        end
      end

      # Returns a sink that takes its headers from the first item.
      #
      # ```
      # sink = Mila::CSV::Sink.for([{ id: 1, total: 20 }], headers: false)
      #
      # sink.to_s              # => "1,20\n"
      # sink.with_headers.to_s # => "id,total\n1,20\n"
      #
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }, { total: 35, id: 2 }, { total: 50 }]).to_s
      # # => "id,total\n1,20\n2,35\n,50\n"
      #
      # sink = Mila::CSV::Sink.for([[:id, :total], [1, 20]], headers: false)
      #
      # sink.with_headers.header_values # => [:id, :total]
      # sink.with_headers.to_s          # => "id,total\n1,20\n"
      # ```
      def with_headers
        first = first_record
        return self unless first

        header_values = first.header_values
        raise ArgumentError, "Header extraction successful but no headers found" if header_values.empty?

        records = enum.lazy.drop(first.header? ? 1 : 0)
        with(headers: true, header_values:, enum: records.map { Record.new(it).values_at(*header_values) })
      end

      # Returns a sink that separates columns with `char`.
      #
      # ```
      # sink = Mila::CSV::Sink.for([{ id: 1, total: 20 }])
      #
      # sink.with_delim("|").to_s  # => "id|total\n1|20\n"
      # sink.with_delim("\t").to_s # => "id\ttotal\n1\t20\n"
      # ```
      def with_delim(char)
        with(col_sep: char)
      end

      # Writes the CSV to `io` and returns the `CSV` that wrote it.
      #
      # ```
      # io = StringIO.new
      #
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }]).write(io)
      # io.string # => "id,total\n1,20\n"
      # ```
      def write(io)
        ::CSV.new(io, **csv_options).tap { |csv| rows.each { csv << it } }
      end

      # Returns the CSV as a string.
      #
      # ```
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }]).to_s # => "id,total\n1,20\n"
      # ```
      def to_s
        ::CSV.generate(**csv_options) { |csv| rows.each { csv << it } }
      end

      # Returns the collection as a `CSV::Table`.
      #
      # ```
      # table = Mila::CSV::Sink.for([{ id: 1, total: 20 }, { id: 2, total: 35 }]).to_table
      #
      # table[:total] # => [20, 35]
      # table.to_a    # => [[:id, :total], [1, 20], [2, 35]]
      # ```
      def to_table
        rows
          .map { ::CSV::Row.new(header_values, it) }
          .then { ::CSV::Table.new(it.to_a, headers: header_values) }
      end

      private

      def first_record
        enum.first(1).map { Record.new(it) }.first
      end

      def rows
        enum.lazy.map { Record.new(it).values }
      end

      def csv_options
        return { col_sep: } unless headers

        { col_sep:, headers: header_values, write_headers: true }
      end
    end
  end
end
