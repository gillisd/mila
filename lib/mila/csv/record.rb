require "csv"

module Mila
  module CSV
    # Record reads the field names and values of one item of a collection.
    #
    # ```
    # record = Mila::CSV::Record.new({ id: 1, total: 20 })
    #
    # record.header_values # => [:id, :total]
    # record.values        # => [1, 20]
    # ```
    #
    class Record < Data.define(:item)
      # The methods a Record tries, in this order, to read the field names of its item.
      #
      # ```
      # Mila::CSV::Record::HEADER_SOURCES # => [:keys, :headers, :members]
      # ```
      HEADER_SOURCES = [:keys, :headers, :members].freeze
      # The methods a Record tries, in this order, to read the field values of its item.
      #
      # ```
      # Mila::CSV::Record::VALUE_SOURCES # => [:values, :deconstruct]
      # ```
      VALUE_SOURCES = [:values, :deconstruct].freeze

      # Returns whether the item holds its values by position rather than by field name.
      #
      # ```
      # Mila::CSV::Record.new([:id, :total]).positional?        # => true
      # Mila::CSV::Record.new({ id: 1, total: 20 }).positional? # => false
      # ```
      def positional?
        item.is_a?(Array)
      end

      # Returns whether the item is structured into fields: an array, a hash, a struct, a data object or a CSV row.
      #
      # ```
      # Mila::CSV::Record.new({ id: 1, total: 20 }).structured? # => true
      # Mila::CSV::Record.new([1, 20]).structured?              # => true
      # Mila::CSV::Record.new(1).structured?                    # => false
      # ```
      def structured?
        positional? || HEADER_SOURCES.any? { item.respond_to?(it) }
      end

      # Returns the field names of the item as symbols.
      #
      # ```
      # Point = Struct.new(:x, :y)
      #
      # Mila::CSV::Record.new({ "id" => 1, "total" => 20 }).header_values # => [:id, :total]
      # Mila::CSV::Record.new(["id", "total"]).header_values              # => [:id, :total]
      # Mila::CSV::Record.new(Point.new(1, 2)).header_values              # => [:x, :y]
      # Mila::CSV::Record.new(1).header_values                            # => raises Mila::CSV::Error
      # ```
      def header_values
        return item.map(&:to_sym) if positional?

        source = HEADER_SOURCES.find { item.respond_to?(it) }
        raise Error, unsupported_item_message unless source

        check_names(item.public_send(source)).map(&:to_sym)
      end

      # Returns the field values of the item.
      #
      # ```
      # Point = Struct.new(:x, :y)
      #
      # Mila::CSV::Record.new({ id: 1, total: 20 }).values # => [1, 20]
      # Mila::CSV::Record.new([1, 20]).values              # => [1, 20]
      # Mila::CSV::Record.new(Point.new(1, 2)).values      # => [1, 2]
      # Mila::CSV::Record.new(1).values                    # => raises Mila::CSV::Error
      # ```
      def values
        source = VALUE_SOURCES.find { item.respond_to?(it) }
        return item.public_send(source) if source
        return item.deconstruct_keys(nil).values if item.respond_to?(:deconstruct_keys)

        raise Error, unsupported_item_message
      end

      # Returns the values of the fields called `names`, in that order.
      #
      # ```
      # Mila::CSV::Record.new({ id: 1, total: 20 }).values_at(:total, :id) # => [20, 1]
      # Mila::CSV::Record.new({ "id" => 1 }).values_at(:id, :total)        # => [1, nil]
      # Mila::CSV::Record.new([1, 20]).values_at(:total, :id)              # => [1, 20]
      # ```
      def values_at(*names)
        return values if positional?

        fields = header_values.zip(values)
        names.map { |name| fields.delete_at(fields.index { it.first == name } || fields.size)&.last }
      end

      private

      def check_names(names)
        others = names.grep_v(::String).grep_v(::Symbol)
        return names if others.empty?

        raise Error, "item #{item.inspect} has field names that are not text: #{others.inspect}"
      end

      def unsupported_item_message
        "cannot write #{item.inspect} (#{item.class}) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row"
      end
    end
  end
end
