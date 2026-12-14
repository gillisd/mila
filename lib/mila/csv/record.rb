require "json"
require "csv"

module Mila
  module CSV
    # Record reads the field names and values of one item of a collection.
    #
    # ```
    # record = Mila::CSV::Record.new({ id: 1, total: 20 })
    #
    # record.column_names # => [:id, :total]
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
      MAX_DEPTH = 100
      NESTING_MESSAGE = "item nests hashes or arrays more than #{MAX_DEPTH} deep".freeze
      private_constant :MAX_DEPTH, :NESTING_MESSAGE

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

      # Returns the field names of the item as symbols. A nested hash adds one name per field inside it, joined
      # with a dot, as mlr does.
      #
      # ```
      # Point = Struct.new(:x, :y)
      #
      # Mila::CSV::Record.new({ "id" => 1, "total" => 20 }).column_names # => [:id, :total]
      # Mila::CSV::Record.new(["id", "total"]).column_names              # => [:id, :total]
      # Mila::CSV::Record.new(Point.new(1, 2)).column_names              # => [:x, :y]
      # Mila::CSV::Record.new({ id: 1, buyer: { name: "a" } }).column_names # => [:id, :"buyer.name"]
      # Mila::CSV::Record.new(1).column_names                            # => raises Mila::CSV::Error
      # ```
      def column_names
        return item.map(&:to_sym) if positional?

        raise Error, unsupported_item_message unless names_source

        fields.map(&:first)
      end

      # Returns the field values of the item, the fields of nested hashes included. An array or hash that
      # stays a single value is written as JSON.
      #
      # ```
      # Point = Struct.new(:x, :y)
      #
      # Mila::CSV::Record.new({ id: 1, total: 20 }).values # => [1, 20]
      # Mila::CSV::Record.new([1, 20]).values              # => [1, 20]
      # Mila::CSV::Record.new(Point.new(1, 2)).values      # => [1, 2]
      # Mila::CSV::Record.new({ buyer: { name: "a" }, tags: ["x"] }).values # => ["a", "[\"x\"]"]
      # Mila::CSV::Record.new(1).values                    # => raises Mila::CSV::Error
      # ```
      def values
        return read_values.map { flatten_cell(it) } if positional? || names_source.nil?

        fields.map(&:last)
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

        fields = column_names.zip(values)
        names.map { |name| fields.delete_at(fields.index { it.first == name } || fields.size)&.last }
      end

      private

      def names_source
        HEADER_SOURCES.find { item.respond_to?(it) }
      end

      def fields
        names = check_names(item.public_send(names_source))
        names.zip(read_values).flat_map { |name, value| flatten(value, under: name.to_sym) }
      end

      def flatten(value, under:, depth: 2)
        return [[under, flatten_cell(value)]] unless value.is_a?(::Hash) && !value.empty?
        raise Error, NESTING_MESSAGE if depth > MAX_DEPTH

        value.flat_map { |key, inner| flatten(inner, under: :"#{under}.#{key}", depth: depth + 1) }
      end

      def flatten_cell(value)
        return value unless value.is_a?(::Array) || value.is_a?(::Hash)

        ::JSON.generate(value, max_nesting: MAX_DEPTH)
      rescue ::JSON::NestingError
        raise Error, NESTING_MESSAGE
      end

      def read_values
        source = VALUE_SOURCES.find { item.respond_to?(it) }
        return item.public_send(source) if source
        return item.deconstruct_keys(nil).values if item.respond_to?(:deconstruct_keys)

        raise Error, unsupported_item_message
      end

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
