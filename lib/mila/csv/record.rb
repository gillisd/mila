module Mila
  module CSV
    ##
    # One item of an enumerable seen as a CSV row. Hashes, arrays, structs,
    # data objects and CSV rows are all supported.
    class Record < Data.define(:item)
      HEADER_SOURCES = [:keys, :headers, :members].freeze
      VALUE_SOURCES = [:values, :deconstruct].freeze

      ##
      # Whether the item can only be a header row, as it carries no field names.
      def header?
        item.is_a?(Array)
      end

      def header_values
        return item.map(&:to_sym) if header?

        source = HEADER_SOURCES.find { item.respond_to?(it) }
        raise ArgumentError, "Not supported #{item}" unless source

        item.public_send(source).map(&:to_sym)
      end

      def values
        source = VALUE_SOURCES.find { item.respond_to?(it) }
        return item.public_send(source) if source
        return item.deconstruct_keys(nil).values if item.respond_to?(:deconstruct_keys)

        raise ArgumentError, "Not supported #{item}"
      end
    end
  end
end
