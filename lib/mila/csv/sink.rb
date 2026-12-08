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
    class Sink < Data.define(:source, :headers, :col_sep)
      # Returns a sink for `enum`. Columns follow the field order of the first item.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # Mila::CSV::Sink.for(orders).to_s                             # => "id,total\n1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, headers: false).to_s             # => "1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, headers: [:order, :amount]).to_s # => "order,amount\n1,20\n2,35\n"
      # Mila::CSV::Sink.for(orders, col_sep: ";").to_s               # => "id;total\n1;20\n2;35\n"
      # Mila::CSV::Sink.for([]).to_s                                 # => ""
      # Mila::CSV::Sink.for(orders, headers: nil)                    # => raises ArgumentError
      # ```
      def self.for(enum, headers: true, col_sep: ",")
        unless headers in true | false | Array
          raise ArgumentError, "headers must be true, false or an Array, not #{headers.inspect}"
        end

        new(source: enum, headers:, col_sep:)
      end

      # Returns a sink that takes its headers from the first item.
      #
      # ```
      # sink = Mila::CSV::Sink.for([{ id: 1, total: 20 }], headers: false)
      #
      # sink.to_s              # => "1,20\n"
      # sink.with_headers.to_s # => "id,total\n1,20\n"
      #
      # Mila::CSV::Sink.for([[:id, :total], [1, 20]], headers: false).with_headers.to_s # => "id,total\n1,20\n"
      # ```
      def with_headers
        with(headers: true)
      end

      # Returns the field names of the first item.
      #
      # ```
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }]).header_values   # => [:id, :total]
      # Mila::CSV::Sink.for([[:id, :total], [1, 20]]).header_values # => [:id, :total]
      # Mila::CSV::Sink.for([]).header_values                       # => []
      # ```
      def header_values
        source.first(1).flat_map { Record.new(it).header_values }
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
        ::CSV.new(io, col_sep:).tap { |csv| each_row { csv << it } }
      end

      # Returns the CSV as a string.
      #
      # ```
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }]).to_s # => "id,total\n1,20\n"
      #
      # Mila::CSV::Sink.for([{ id: 1, total: 20 }, { total: 35, id: 2 }, { total: 50 }]).to_s
      # # => "id,total\n1,20\n2,35\n,50\n"
      #
      # Mila::CSV::Sink.for([[1, 20]]).to_s
      # # => raises Mila::CSV::Error, "first row [1, 20] was taken as headers; pass headers: false to write it as data"
      # ```
      def to_s
        ::CSV.generate(col_sep:) { |csv| each_row { csv << it } }
      end

      # Returns the collection as a `CSV::Table`, whose headers are the first row.
      #
      # ```
      # table = Mila::CSV::Sink.for([{ id: 1, total: 20 }, { id: 2, total: 35 }]).to_table
      #
      # table[:total] # => [20, 35]
      # table.to_a    # => [[:id, :total], [1, 20], [2, 35]]
      # ```
      def to_table
        header_row, *rows = each_row.to_a
        ::CSV::Table.new(rows.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
      end

      private

      def each_row
        return enum_for(__method__) unless block_given?

        columns = nil
        source.each do
          record = Record.new(it)
          next yield record.values_at(*columns) if columns

          columns = columns_of(record)
          yield header_row_for(columns) if headers
          yield record.values_at(*columns) unless taken_as_headers?(record)
        end
      end

      def columns_of(record)
        return names_in_header_row(record) if taken_as_headers?(record)
        return [] if record.positional?

        record.header_values.tap do
          raise Error, "first item #{record.item.inspect} has no fields to use as headers" if it.empty?
        end
      end

      def names_in_header_row(record)
        return record.header_values if record.item.all? { it in String | Symbol }

        raise Error, "first row #{record.item.inspect} was taken as headers; pass headers: false to write it as data"
      end

      def header_row_for(columns)
        return columns if headers == true

        headers.map(&:to_sym)
      end

      def taken_as_headers?(record)
        headers == true && record.positional?
      end
    end
  end
end
