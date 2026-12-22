module Mila
  module CSV
    # RowSequence is the rows one write of a Document produces: the header row, if written, then a row for each
    # item, or a single line when the items are values. It reads the source once, and its first item decides
    # between a Layout and a ValueLine.
    class RowSequence # :nodoc:
      include Enumerable

      def initialize(source, heading:)
        @source = source
        @heading = heading
      end

      # Returns the names the header row has, reading no more than the first item.
      def column_names
        first = @source.first(1)
        return @heading.given_names.to_a if first.empty?

        first_item = Item.new(first.first)
        build_form(first_item).column_names
      end

      def each(&)
        @form = nil
        @source.each do |*values|
          item = Item.new(values.size == 1 ? values.first : values)
          add(item, &)
        end
        finish(&)
        self
      end

      private

      def build_form(first)
        (first.structured? ? Layout : ValueLine).new(first, heading: @heading)
      end

      def add(item, &)
        case @form
        in nil then start(item, &)
        in ValueLine then @form.add(item)
        in Layout then yield @form.row_for(item)
        end
      end

      def start(item)
        @form = build_form(item)
        return if @form.is_a?(ValueLine)

        yield @form.header_row if @heading.written?
        yield @form.first_row unless @form.header_item?
      end

      def finish
        case @form
        in ValueLine then yield @form.to_a
        in nil if @heading.written? && @heading.given_names then yield @heading.given_names
        else nil
        end
      end
    end
    private_constant :RowSequence
  end
end
