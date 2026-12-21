module Mila
  module CSV
    # Heading is what the `headers` and `write_headers` options say about the header row of a written collection:
    # where its names come from, whether it is written, and whether it is for a table, which always has one.
    class Heading < Data.define(:given, :written, :table) # :nodoc:
      alias written? written
      alias table? table

      # Returns the heading for `headers`: true, false or an Array of names, each named once.
      def self.for(headers, write_headers: true)
        verify_headers(headers)
        new(given: headers, written: headers != false && write_headers, table: false)
      end

      def self.verify_headers(headers)
        return if headers in true | false

        unless headers.is_a?(::Array) && headers.any? && headers.all? { it in String | Symbol }
          raise ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not #{headers.inspect}"
        end
        return if headers.uniq(&:to_sym).size == headers.size

        raise ArgumentError, "headers must name each column once, not #{headers.inspect}"
      end
      private_class_method :verify_headers

      # Returns the given names as symbols, or nil when the first item decides them.
      def given_names
        given.map(&:to_sym) if given.is_a?(::Array)
      end

      # Returns whether the names are those of the first item, which is a header row when it is an array.
      def first_item_names?
        given == true
      end

      # Returns whether an array that comes first is data rather than a header row.
      def first_item_data?
        given == false
      end

      # Returns the same heading for a table.
      def for_table
        with(written: true, table: true)
      end
    end
    private_constant :Heading
  end
end
