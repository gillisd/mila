module Mila
  module CSV
    # Layout is what the first item of a collection decides about how the whole collection is written: its
    # columns, its header row, whether it is itself the header row, and whether the collection is one line of
    # values instead of records. Every later item is checked against it.
    #
    # ```
    # layout = Mila::CSV::Layout.for(Mila::CSV::Record.new({ id: 1, total: 20 }), headers: true)
    #
    # layout.column_names                                    # => [:id, :total]
    # layout.header_row                                      # => [:id, :total]
    # layout.row_for(Mila::CSV::Record.new({ total: 35, id: 2 })) # => [2, 35]
    # ```
    #
    class Layout # :nodoc:
      # Returns the layout that `record`, the first item, decides with the document's `headers` option.
      #
      # ```
      # Mila::CSV::Layout.for(Mila::CSV::Record.new([:id]), headers: true).header_item? # => true
      # Mila::CSV::Layout.for(Mila::CSV::Record.new(1), headers: true).values?          # => true
      # Mila::CSV::Layout.for(Mila::CSV::Record.new(1), headers: [:a])
      # # => raises Mila::CSV::Error, "headers name columns, but the first item, 1, is a value"
      # ```
      def self.for(record, headers:)
        new(record, headers:)
      end

      # The names of the columns that later items are written under, or none when they are written by position.
      attr_reader :column_names

      def initialize(first, headers:) # :nodoc:
        @first = first
        @headers = headers
        @column_names = values? ? reject_given_headers : find_columns
        freeze
      end

      # Returns whether the collection is one line of values, because its first item is not a record.
      def values?
        !@first.structured?
      end

      # Returns whether the first item is the header row rather than data.
      def header_item?
        @headers == true && @first.positional?
      end

      # Returns the names of the first item's fields, which must be text.
      def names
        reject_empty
        return @first.column_names if holds_text_names?

        raise Error, "first item #{@first.item.inspect} has values that are not text, so it has no column names"
      end

      # Returns the names a document gives as its column names: none for a line of values, else the first item's.
      def header_names
        values? ? [] : names
      end

      # Returns the header row: the given headers or the first item's names.
      def header_row
        if @headers == false && @first.positional?
          raise Error, "first item #{@first.item.inspect} has no names to use as table headers; " \
                       "pass headers: true or an Array"
        end
        return names unless @headers in Array

        reject_misfit_headers
        @headers.map(&:to_sym)
      end

      # Returns the row the first item is written as, or the start of the line of values.
      def first_row
        values? ? [@first.item] : @first.values_at(*column_names)
      end

      # Raises when the collection is a line of values, which has no columns to make a table from.
      def verify_table
        return unless values?

        raise Error, "the first item, #{@first.item.inspect}, is a value, so there are no columns to make a table from"
      end

      # Returns the row a later item is written as, or raises when it does not fit the first item's columns.
      def row_for(record)
        reject_value(record)
        return build_positional_row(record) if record.positional?

        extra = find_extra_fields(record)
        return record.values_at(*column_names) if extra.empty?

        raise Error, "item #{record.item.inspect} has fields #{extra.inspect} that the first item has no column for"
      end

      # Returns the value a later item adds to the line of values, or raises when it is a record.
      def value_for(record)
        return record.item unless record.structured?

        raise Error, "item #{record.item.inspect} is a record, but the first item, #{@first.item.inspect}, is a value"
      end

      private

      def reject_given_headers
        return [] unless @headers in Array

        raise Error, "headers name columns, but the first item, #{@first.item.inspect}, is a value"
      end

      def find_columns
        reject_empty
        return names_of_header_item if header_item?
        return [] if @first.positional?

        @first.column_names
      end

      def names_of_header_item
        return @first.column_names if holds_text_names?

        raise Error, "first item #{@first.item.inspect} was taken as headers; pass headers: false to write it as data"
      end

      def reject_empty
        raise Error, "first item #{@first.item.inspect} has no fields to use as columns" if @first.values.empty?
      end

      def holds_text_names?
        !@first.positional? || @first.item.all? { it in String | Symbol }
      end

      def reject_misfit_headers
        return if @headers.size == @first.values.size

        columns = @headers.size == 1 ? "column" : "columns"
        raise Error, "headers #{@headers.inspect} name #{@headers.size} #{columns} " \
                     "but the first item has #{@first.values.size}"
      end

      def reject_value(record)
        return if record.structured?

        raise Error, "item #{record.item.inspect} is a value, but the first item, #{@first.item.inspect}, is a record"
      end

      def find_extra_fields(record)
        names = record.column_names
        names -= names.zip(record.values).filter_map { |name, value| name if stands_for_nested?(name, value:) }
        names.tally.flat_map { |name, count| [name] * (count - column_names.count(name)).clamp(0, count) }
      end

      def stands_for_nested?(name, value:)
        (value.nil? || value == "{}") && column_names.any? { it.start_with?("#{name}.") }
      end

      def build_positional_row(record)
        values = record.values
        width = column_names.size
        return values if width.zero?
        return values + Array.new(width - values.size) if values.size <= width

        raise Error, "item #{record.item.inspect} has #{values.size} values " \
                     "but the first item has #{width} #{width == 1 ? "column" : "columns"}"
      end
    end
    private_constant :Layout
  end
end
