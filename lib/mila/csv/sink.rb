module Mila
  module CSV
    ##
    # Where the items of an enumerable end up as CSV: a string, an IO or a
    # <tt>CSV::Table</tt>.
    #
    # With <tt>headers: true</tt> the headers are taken from the first item. An
    # array of headers is used as given, and +false+ leaves the headers out.
    class Sink < Data.define(:enum, :headers, :header_values, :col_sep)
      def self.for(enum, headers: true, col_sep: ",")
        sink = new(enum: enum.to_enum, headers: false, header_values: [], col_sep:)
        case headers
        in true then sink.with_headers
        in false then sink
        in Array then sink.with(headers: true, header_values: headers.map(&:to_sym))
        end
      end

      ##
      # A sink whose headers are taken from the first item. A first item that
      # is an array is the header row itself and is not written again as data.
      def with_headers
        first = Record.new(enum.peek)
        header_values = first.header_values
        raise ArgumentError, "Header extraction successful but no headers found" if header_values.empty?

        with(headers: true, header_values:, enum: first.header? ? enum.lazy.drop(1) : enum)
      rescue StopIteration
        self
      end

      def with_delim(char)
        with(col_sep: char)
      end

      def write(io)
        ::CSV.new(io, **csv_options).tap { |csv| rows.each { csv << it } }
      end

      def to_s
        ::CSV.generate(**csv_options) { |csv| rows.each { csv << it } }
      end

      def to_table
        rows
          .map { ::CSV::Row.new(header_values, it) }
          .then { ::CSV::Table.new(it.to_a, headers: header_values) }
      end

      private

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
