require "csv"
require "json"

module Mila
  module CSV
    # Item is one item of a written collection: a record, whose fields have names; a row, which is an array of
    # cells; or a single value. The records nested in a record are flattened into dotted names, and whatever else
    # nests in a cell is written as JSON.
    class Item # :nodoc:
      MAX_DEPTH = 100
      private_constant :MAX_DEPTH

      # What the item is written as: a :record by the names of its fields, a :row as it is, or a :value as one
      # cell.
      attr_reader :object, :shape

      # The names of the record's own fields as it gives them, before any nested in them are flattened.
      attr_reader :own_names

      # Returns whether `object` has named fields: a hash, a struct, a data object or a CSV row.
      def self.record?(object)
        object in ::Hash | ::Struct | ::Data | ::CSV::Row
      end

      # Returns the names and values of a record as it gives them, or nil for anything else. Every reading of a
      # record goes through here, so that it is read one way.
      def self.pairs_of(value)
        case value
        in ::CSV::Row then value.headers.zip(value.fields)
        in ::Hash | ::Struct | ::Data then value.to_h.to_a
        else nil
        end
      end

      # Takes the `pairs` of the object when they were read already, so that it is read once.
      def initialize(object, pairs: nil)
        @object = object
        @shape = find_shape
        @fields = flatten_fields(pairs || Item.pairs_of(object)) if shape == :record
        freeze
      end

      # Returns the names of the record's fields as symbols, or nil when the item has none.
      def field_names
        @fields&.keys
      end

      # Returns the row as its cells.
      def cells
        object.map { cell_for(it) }
      end

      # Returns the item as one cell.
      def cell
        cell_for(object)
      end

      # Returns the cells of the fields called `names`, in that order, blank where the record has no such field.
      def pick_cells(names)
        @fields.values_at(*names).map { cell_for(it) }
      end

      # Returns the names of the fields that are not among `names`. A nil or empty field stands for the record
      # nested under its name.
      def find_extra_names(names)
        extra = field_names - names
        extra.reject { |name| blank?(name) && names.any? { it.start_with?("#{name}.") } }
      end

      private

      def find_shape
        return :record if Item.record?(object)

        object.is_a?(::Array) ? :row : :value
      end

      def blank?(name)
        @fields[name].nil? || @fields[name] == {}
      end

      def flatten_fields(own_pairs)
        @own_names = own_pairs.map(&:first)
        pairs = flatten_pairs(own_pairs)
        fields = pairs.to_h
        return fields if fields.size == pairs.size

        repeated = pairs.map(&:first).tally.max_by(&:last).first
        raise Error, "item #{object.inspect} has the field name #{repeated.inspect} more than once"
      end

      def flatten_pairs(pairs, under: nil, depth: 1)
        verify_depth(depth)
        pairs.flat_map do |name, value|
          name = under ? :"#{under}.#{name}" : :"#{name}"
          nested = Item.pairs_of(value).to_a
          nested.empty? ? [[name, value]] : flatten_pairs(nested, under: name, depth: depth + 1)
        end
      end

      def cell_for(value)
        return value unless value in ::Hash | ::Array | ::Set | ::Struct | ::Data

        begin
          prepared = prepare_json(value, depth: 1)
          ::JSON.generate(prepared)
        rescue ::JSON::GeneratorError => e
          raise Error, "item #{object.inspect} cannot be written as JSON: #{e.message}"
        end
      end

      def prepare_json(value, depth:)
        verify_depth(depth)
        case value
        in ::Struct | ::Data then prepare_json(value.to_h, depth:)
        in ::Hash then value.transform_values { prepare_json(it, depth: depth + 1) }
        in ::Array | ::Set then value.map { prepare_json(it, depth: depth + 1) }
        else value
        end
      end

      # Raises for an item that nests too deep to be anything but one that contains itself.
      def verify_depth(depth)
        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH
      end
    end
    private_constant :Item
  end
end
