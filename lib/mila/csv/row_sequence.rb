module Mila
  module CSV
    # RowSequence is the rows one write of a Document produces: the header row, if there is one, then the rows of
    # the Layout that the first item decides. It reads the source once.
    class RowSequence # :nodoc:
      include Enumerable

      def initialize(source, names:, headed:)
        @source = source
        @names = names
        @headed = headed
      end

      # Returns the names of the columns, reading no more than the first item.
      def column_names
        first = @source.each_entry.first(1)
        return @names.to_a if first.empty?

        first_item = Item.new(first.first)
        Layout.new(first_item, names: @names).names.to_a
      end

      def each(&)
        layout = nil
        @source.each_entry do
          next layout.add(it, &) if layout

          layout = begin_layout(it, &)
        end
        layout ? layout.finish(&) : write_header(@names, &)
        self
      end

      private

      def begin_layout(object, &)
        first = Item.new(object)
        layout = Layout.new(first, names: @names)
        write_header(layout.names, &)
        layout.add_first(&)
        layout
      end

      def write_header(names)
        yield names if @headed && names
      end
    end
    private_constant :RowSequence
  end
end
