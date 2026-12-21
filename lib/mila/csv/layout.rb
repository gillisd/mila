module Mila
  module CSV
    # Layout is what the first record of a collection decides about how the whole collection is written: its
    # columns, its header row, and whether it is itself the header row. Every later item is checked against it.
    class Layout # :nodoc:
      # The fields a later item is written by, in column order; none when the columns have no names.
      attr_reader :field_names

      def initialize(first, heading:)
        @first = first
        @heading = heading
        verify_width
        @field_names = find_field_names
        @positions = find_positions
        freeze
      end

      # Returns the names a header row has: the given names or the field names.
      def column_names
        @heading.given_names || field_names
      end

      # Returns whether the first item is the header row rather than data.
      def header_item?
        @first.positional? && (@heading.first_item_names? || (@first.text? && given_field_names?))
      end

      # Returns the header row, or raises when the columns have no names.
      def header_row
        return column_names if column_names.any?

        raise Error, "first item #{@first.object.inspect} has no names to use as table headers; " \
                     "pass headers: true or an Array"
      end

      # Returns the row the first item is written as, unless it is the header row.
      def first_row
        @first.positional? ? @first.values : @first.pick_values(*field_names)
      end

      # Returns the row a later item is written as, or raises when it does not fit the first item's columns.
      def row_for(item)
        reject_value(item)
        return build_positional_row(item) if item.positional?
        return item.values if item.field_names == field_names

        extra = item.find_extra_names(field_names)
        return item.pick_values(*field_names) if extra.empty?

        raise Error, "item #{item.object.inspect} has fields #{extra.inspect} that the first item has no column for"
      end

      private

      def verify_width
        first_text = @first.object.inspect
        raise Error, "first item #{first_text} has no fields to use as columns" if @first.values.empty?
        return if [nil, @first.values.size].include?(@heading.given_names&.size)

        raise Error, "headers #{@heading.given.inspect} do not fit the fields of the first item, #{first_text}"
      end

      def find_field_names
        return verify_header_item if @first.positional? && @heading.first_item_names?
        return @heading.given_names if @heading.given_names && (@first.positional? || given_field_names?)

        @first.positional? ? [] : @first.field_names
      end

      # Returns whether the given names are the first item's own, in any order.
      def given_field_names?
        @heading.given_names&.sort == @first.field_names.sort
      end

      def verify_header_item
        first_text = @first.object.inspect
        unless @first.text?
          raise Error, "first item #{first_text} was taken as headers; pass headers: false to write it as data"
        end

        name, count = @first.field_names.tally.max_by(&:last)
        raise Error, "header row #{first_text} names #{name.inspect} more than once" if count > 1

        @first.field_names
      end

      # Returns where in a positional row each column is.
      def find_positions
        return field_names.each_index.to_a unless header_item?

        column_names.map { @first.field_names.index(it) }
      end

      def reject_value(item)
        return if item.structured?

        raise Error, "item #{item.object.inspect} is a value, but the first item, #{@first.object.inspect}, is a record"
      end

      def build_positional_row(item)
        values = item.values
        width = field_names.size
        return values if width.zero?
        return values.values_at(*@positions) if values.size <= width

        raise Error, "item #{item.object.inspect} has more values than the first item has columns"
      end
    end
    private_constant :Layout
  end
end
