module Mila
  module CSV
    # RowSequence is the rows one write of a Document produces: the header row, if named, then a row for each
    # item, or a single line when the items are values. It reads the source once and decides its Layout from the
    # first item.
    #
    # ```
    # rows = Mila::CSV::RowSequence.new([{ id: 1 }, { id: 2 }], headers: true, named: true)
    # rows.each { p it } # prints [:id], [1], [2] and returns the Layout
    # ```
    #
    class RowSequence # :nodoc:
      def initialize(source, headers:, named:)
        @source = source
        @headers = headers
        @named = named
        @layout = nil
        @line = []
      end

      # Yields each row and returns the Layout, or nil when the source is empty.
      def each(&)
        @source.each { add(Record.new(it), &) }
        finish(&)
      end

      private

      def add(record, &)
        return start(record, &) unless @layout

        @layout.values? ? @line << @layout.value_for(record) : yield(@layout.row_for(record))
      end

      def start(record)
        @layout = Layout.for(record, headers: @headers)
        return @line.concat(@layout.first_row) if @layout.values?

        yield @layout.header_row if @named
        yield @layout.first_row unless @layout.header_item?
      end

      def finish
        yield @line if @layout&.values?
        yield @headers.map(&:to_sym) if @layout.nil? && @named && @headers.is_a?(Array)
        @layout
      end
    end
    private_constant :RowSequence
  end
end
