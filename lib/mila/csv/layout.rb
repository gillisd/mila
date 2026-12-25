module Mila
  module CSV
    # Layout is what the first item of a collection decides about how the whole collection is written: records by
    # the names of their fields, rows as they are, or values as one line. Every later item has to be the same.
    # A record that has the first record's fields is written as its values, without being read field by field.
    class Layout # :nodoc:
      # The header row: the given names, or else the field names of the first record.
      attr_reader :names

      def initialize(first, names:)
        raise Error, "first item #{first.object.inspect} has no fields to use as columns" if first.field_names == []

        @first = first
        @picked = !names.nil?
        @names = names || first.field_names
        @keys = @names&.map { :"#{it}" }
        @schema = Schema.new(first) if first.shape == :record && @keys == first.field_names
        @line = []
      end

      # Yields the row that the first item is written as, or keeps its value for the line.
      def add_first(&)
        add_item(@first, &)
      end

      # Yields the row that `object` is written as, or keeps a value for the line.
      def add(object, &)
        pairs = Item.pairs_of(object) if @schema
        values = @schema&.values_from(pairs)
        return yield values if values

        item = Item.new(object, pairs:)
        add_item(item, &)
      end

      # Yields the line of values, if that is what the items were.
      def finish
        yield @line if @first.shape == :value
      end

      private

      def add_item(item)
        verify_shape(item)
        verify_columns(item)
        case item.shape
        in :record then yield item.pick_cells(@keys)
        in :row then yield item.cells
        in :value then @line << item.cell
        end
      end

      def verify_shape(item)
        return if item.shape == @first.shape

        raise Error, "item #{item.object.inspect} is a #{item.shape}, " \
                     "but the first item, #{@first.object.inspect}, is a #{@first.shape}"
      end

      # A field that a record lacks is blank, but a field with no column raises rather than be left out, unless
      # the names were given, which picks the columns.
      def verify_columns(item)
        return if @picked || item.shape != :record

        extra = item.find_extra_names(@keys)
        return if extra.empty?

        raise Error, "item #{item.object.inspect} has fields #{extra.inspect} that the first item has no column for"
      end
    end
    private_constant :Layout
  end
end
