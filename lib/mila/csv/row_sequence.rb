module Mila
  module CSV
    # RowSequence is the rows one write of a Document produces: the header row, if named, then a row for each
    # item, or a single line when the items are values. It reads the source once, deciding its Layout from the
    # first item.
    class RowSequence # :nodoc:
      include Enumerable

      # The Layout the first item decided, once the rows have been read; nil for an empty source.
      attr_reader :layout

      def initialize(source, headers:, named:)
        @source = source
        @headers = headers
        @named = named
      end

      # Yields each row.
      def each(&)
        @layout = nil
        @line = []
        @source.each { |*item| add(Record.new(item.size == 1 ? item.first : item), &) }
        finish(&)
        self
      end

      private

      def add(record, &)
        return start(record, &) unless @layout

        if @layout.values?
          @line << @layout.value_for(record)
        else
          yield @layout.row_for(record)
        end
      end

      def finish
        yield @line if @layout&.values?
        yield @headers.map(&:to_sym) if @layout.nil? && @named && @headers.is_a?(Array)
      end

      def start(record)
        @layout = Layout.new(record, headers: @headers)
        return @line.concat(@layout.first_row) if @layout.values?

        yield @layout.header_row if @named
        yield @layout.first_row unless @layout.header_item?
      end
    end
    private_constant :RowSequence
  end
end
