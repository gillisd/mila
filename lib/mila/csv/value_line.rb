module Mila
  module CSV
    # ValueLine is the one line a collection of values is written as, when its first item is not a record.
    class ValueLine # :nodoc:
      def initialize(first, heading:)
        @first = first
        @values = [first.value]
        raise Error, "headers name columns, but the first item, #{first_text}, is a value" if heading.given_names
        return unless heading.table?

        raise Error, "the first item, #{first_text}, is a value, so there are no columns to make a table from"
      end

      # Returns no names, since the values are not columns.
      def column_names
        []
      end

      # Adds the value of a later item, or raises when it is a record.
      def add(item)
        if item.structured?
          raise Error, "item #{item.object.inspect} is a record, but the first item, #{first_text}, is a value"
        end

        @values << item.value
      end

      # Returns the values, one for each item.
      def to_a
        @values
      end

      private

      def first_text
        @first.object.inspect
      end
    end
    private_constant :ValueLine
  end
end
