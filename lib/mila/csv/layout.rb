module Mila
  module CSV
    # Layout is what the first item of a collection decides about how the whole collection is written: its
    # columns, its header row, whether it is itself the header row, and whether the collection is one line of
    # values instead of records. Every later item is checked against it.
    class Layout # :nodoc:
      attr_reader :column_names

      def initialize(first, headers:)
        @first = first
        @headers = headers
        @column_names = values? ? reject_given_headers : find_columns
        reject_misfit_headers if @headers.is_a?(Array) && !values?
        @positions = find_positions
        freeze
      end

      # Returns whether the collection is one line of values, because its first item is not a record.
      def values?
        !@first.structured?
      end

      # Returns whether the first item is the header row rather than data.
      def header_item?
        return false unless @first.positional?

        @headers == true || (@headers.is_a?(Array) && @first.item.all? { it in String | Symbol } &&
                             @first.item.map(&:to_sym).sort == given_names.sort)
      end

      # Returns the header row: the given headers or the first item's names.
      def header_row
        if @headers == false && @first.positional?
          raise Error, "first item #{@first.item.inspect} has no names to use as table headers; " \
                       "pass headers: true or an Array"
        end
        @headers.is_a?(Array) ? given_names : names
      end

      # Returns the row the first item is written as, or the start of the line of values.
      def first_row
        return [@first.value] if values?

        @first.positional? ? @first.values : @first.pick_values(*column_names)
      end

      # Raises when the collection is a line of values, which has no columns to make a table from.
      def verify_table
        return unless values?

        raise Error, "the first item, #{@first.item.inspect}, is a value, so there are no columns to make a table from"
      end

      # Returns the row a later item is written as, or raises when it does not fit the first item's columns.
      def row_for(record)
        reject_misfit(record)
        return build_positional_row(record) if record.positional?
        return record.values if record.column_names == column_names

        extra = find_extra_fields(record)
        return record.pick_values(*column_names) if extra.empty?

        raise Error, "item #{record.item.inspect} has fields #{extra.inspect} that the first item has no column for"
      end

      # Returns the value a later item adds to the line of values, or raises when it is a record.
      def value_for(record)
        return record.value unless record.structured?

        raise Error, "item #{record.item.inspect} is a record, but the first item, #{@first.item.inspect}, is a value"
      end

      private

      def find_positions
        return (0...column_names.size).to_a unless header_item? && @headers.is_a?(Array)

        unused = @first.column_names.each_with_index.to_a
        column_names.map { |name| unused.delete_at(unused.index { it.first == name }).last }
      end

      def given_names
        @headers.map(&:to_sym)
      end

      def names
        reject_empty
        verify_text_names("has values that are not text, so it has no column names")
      end

      def reject_given_headers
        return [] unless @headers in Array

        raise Error, "headers name columns, but the first item, #{@first.item.inspect}, is a value"
      end

      def find_columns
        reject_empty
        return find_header_item_columns if header_item?
        return given_names if given_headers_name_columns?

        @first.positional? ? [] : @first.column_names
      end

      def given_headers_name_columns?
        @headers.is_a?(Array) && (@first.positional? || given_names.sort == @first.column_names.sort)
      end

      def find_header_item_columns
        names = verify_text_names("was taken as headers; pass headers: false to write it as data")
        @headers.is_a?(Array) ? given_names : names
      end

      def verify_text_names(complaint)
        return @first.column_names if !@first.positional? || @first.item.all? { it in String | Symbol }

        raise Error, "first item #{@first.item.inspect} #{complaint}"
      end

      def reject_empty
        raise Error, "first item #{@first.item.inspect} has no fields to use as columns" if @first.values.empty?
      end

      def reject_misfit_headers
        return if @headers.size == @first.values.size

        raise Error, "headers #{@headers.inspect} do not fit the fields of the first item, #{@first.item.inspect}"
      end

      def reject_misfit(record)
        return if record.structured?

        raise Error, "item #{record.item.inspect} is a value, but the first item, #{@first.item.inspect}, is a record"
      end

      def find_extra_fields(record)
        names = record.fields.reject { |name, value| stands_for_nested?(name, value:) }.map(&:first)
        names.tally.flat_map { |name, count| [name] * (count - column_names.count(name)).clamp(0..) }
      end

      def stands_for_nested?(name, value:)
        (value.nil? || Record.empty_hash?(value)) && column_names.any? { it.start_with?("#{name}.") }
      end

      def build_positional_row(record)
        values = record.values
        width = column_names.size
        return values if width.zero?
        return values.values_at(*@positions) if values.size <= width

        raise Error, "item #{record.item.inspect} has more values than the first item has columns"
      end
    end
    private_constant :Layout
  end
end
