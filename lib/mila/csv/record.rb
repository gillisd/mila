require "json"

module Mila
  module CSV
    # Record reads the field names and values of one item written as CSV, nested hashes, structs and data objects
    # flattened into dotted names.
    class Record # :nodoc:
      NAME_SOURCES = [:keys, :headers, :members].freeze
      VALUE_SOURCES = [:values, :deconstruct].freeze
      MAX_DEPTH = 100
      EMPTY = (+"{}").freeze
      private_constant :NAME_SOURCES, :VALUE_SOURCES, :MAX_DEPTH, :EMPTY

      attr_reader :item, :fields

      # Returns whether `cell` stands for an empty nested hash.
      def self.empty_hash?(cell)
        cell.equal?(EMPTY)
      end

      def initialize(item)
        @item = item
        @fields = named? ? read_fields : nil
        freeze
      end

      # Returns whether the item holds its values by position.
      def positional?
        item.is_a?(::Array)
      end

      # Returns whether the item has fields: an array, a hash, a struct, a data object or a CSV row.
      def structured?
        positional? || named?
      end

      # Returns the field names of the item as symbols.
      def column_names
        positional? ? item.map(&:to_sym) : named_fields.map(&:first)
      end

      # Returns the field values of the item.
      def values
        positional? ? item.map { cell_for(it) } : named_fields.map(&:last)
      end

      # Returns the item as one cell of a line of values.
      def value
        cell_for(item)
      end

      # Returns the values of the fields called `names`, in that order, each field used once.
      def values_at(*names)
        pairs = named_fields.dup
        names.map { |name| (index = pairs.index { it.first == name }) && pairs.delete_at(index).last }
      end

      private

      def named?
        NAME_SOURCES.any? { item.respond_to?(it) } && VALUE_SOURCES.any? { item.respond_to?(it) }
      end

      def named_fields
        fields or raise Error, "cannot write #{item.inspect} (#{item.class}) as a CSV row; " \
                               "expected a Hash, Array, Struct, Data or CSV::Row"
      end

      def read_fields
        names = verify_names(item.is_a?(::Hash) ? item.keys : read(NAME_SOURCES))
        values = item.is_a?(::Hash) ? item.values : read(VALUE_SOURCES)
        names.zip(values).flat_map { |name, value| flatten(value, under: name.to_sym) }
      end

      def read(sources)
        item.public_send(sources.find { item.respond_to?(it) })
      end

      def verify_names(names)
        others = names.reject { it.is_a?(::Symbol) || it.is_a?(::String) }
        raise Error, "item #{item.inspect} has field names that are not text: #{others.inspect}" unless others.empty?

        unwritable = names.reject { it.encoding.ascii_compatible? }
        return names if unwritable.empty?

        raise Error, "item has field names in an encoding CSV cannot write: #{unwritable.inspect}"
      end

      def flatten(value, under:, depth: 2)
        case value
        when ::Struct, ::Data then flatten(value.to_h, under:, depth:)
        when ::Hash then value.empty? ? [[under, EMPTY]] : flatten_hash(value, under:, depth:)
        else [[under, cell_for(value)]]
        end
      end

      def flatten_hash(hash, under:, depth:)
        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH

        verify_names(hash.keys)
        hash.flat_map { |key, inner| flatten(inner, under: join_name(under, key:), depth: depth + 1) }
      end

      def join_name(under, key:)
        :"#{under}.#{key}"
      rescue Encoding::CompatibilityError
        :"#{under.to_s.b}.#{key.to_s.b}"
      end

      def cell_for(value)
        case value
        when ::Hash then value.empty? ? EMPTY : generate_json(value)
        when ::Array, ::Set, ::Struct, ::Data then generate_json(value)
        else value
        end
      end

      def generate_json(value)
        ::JSON.generate(prepare_json(value, depth: 1))
      rescue ::JSON::GeneratorError => e
        raise Error, "item #{item.inspect} cannot be written as JSON: #{e.message}"
      end

      def prepare_json(value, depth:)
        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH

        case value
        when ::Struct, ::Data then prepare_json(value.to_h, depth:)
        when ::Hash then value.transform_values { prepare_json(it, depth: depth + 1) }
        when ::Array, ::Set then value.map { prepare_json(it, depth: depth + 1) }
        else value
        end
      end
    end
    private_constant :Record
  end
end
