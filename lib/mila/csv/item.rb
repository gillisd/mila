require "json"

module Mila
  module CSV
    # Item reads the field names and values of one item written as CSV, nested hashes, structs and data objects
    # flattened into dotted names.
    class Item # :nodoc:
      NAME_SOURCES = [:keys, :headers, :members].freeze
      VALUE_SOURCES = [:values, :deconstruct].freeze
      MAX_DEPTH = 100
      # Told apart from a field whose text is "{}" by its identity.
      EMPTY = (+"{}").freeze
      private_constant :NAME_SOURCES, :VALUE_SOURCES, :MAX_DEPTH, :EMPTY

      attr_reader :object, :fields

      # Reads the names and values of a struct or data object from its hash, since its own members may be called
      # `keys` or `values`.
      def initialize(object)
        @object = object
        @source = object.is_a?(::Struct) || object.is_a?(::Data) ? object.to_h : object
        @fields = named? ? read_fields : nil
        freeze
      end

      # Returns whether the item holds its values by position.
      def positional?
        object.is_a?(::Array)
      end

      # Returns whether the item has fields: an array, a hash, a struct, a data object or a CSV row.
      def structured?
        positional? || named?
      end

      # Returns whether the item is an array of nothing but Strings and Symbols, as a header row is.
      def text?
        positional? && object.all? { it in ::String | ::Symbol }
      end

      # Returns the field names of the item as symbols.
      def field_names
        positional? ? object.map(&:to_sym) : named_fields.map(&:first)
      end

      # Returns the field values of the item.
      def values
        positional? ? object.map { cell_for(it) } : named_fields.map(&:last)
      end

      # Returns the item as one cell of a line of values.
      def value
        cell_for(object)
      end

      # Returns the values of the fields called `names`, in that order.
      def pick_values(*names)
        named_fields.to_h.values_at(*names)
      end

      # Returns the names of the fields that have no place among `field_names`. A nil or empty nested hash stands for
      # the fields of a nested hash.
      def find_extra_names(field_names)
        extra = named_fields.reject { |name, value| blank_nested?(value) && nested_name?(name, field_names:) }
        extra.map(&:first) - field_names
      end

      private

      def blank_nested?(value)
        value.nil? || value.equal?(EMPTY)
      end

      def nested_name?(name, field_names:)
        field_names.any? { it.start_with?("#{name}.") }
      end

      def named?
        NAME_SOURCES.any? { @source.respond_to?(it) } && VALUE_SOURCES.any? { @source.respond_to?(it) }
      end

      def named_fields
        fields or raise Error, "cannot write #{object.inspect} (#{object.class}) as a CSV row; " \
                               "expected a Hash, Array, Struct, Data or CSV::Row"
      end

      def read_fields
        names = read(NAME_SOURCES)
        verify_names(names)
        values = read(VALUE_SOURCES)
        reject_mismatch(names, values:)
        pairs = names.zip(values)
        verify_unique(pairs.flat_map { |name, value| flatten(value, under: name.to_sym) })
      end

      def reject_mismatch(names, values:)
        return if names.size == values.size

        counts = [count_out(names, noun: "field name"), count_out(values, noun: "value")]
        raise Error, "item #{object.inspect} has #{counts.join(" but ")}"
      end

      def count_out(list, noun:)
        "#{list.size} #{noun}#{"s" unless list.size == 1}"
      end

      def verify_unique(fields)
        names = fields.map(&:first)
        return fields if names.uniq.size == names.size

        repeated = names.tally.max_by(&:last).first
        raise Error, "item #{object.inspect} has the field name #{repeated.inspect} more than once"
      end

      def read(sources)
        @source.public_send(sources.find { @source.respond_to?(it) })
      end

      def verify_names(names)
        others = names.reject { it.is_a?(::Symbol) || it.is_a?(::String) }
        return names if others.empty?

        raise Error, "item #{object.inspect} has field names that are not text: #{others.inspect}"
      end

      def flatten(value, under:, depth: 2)
        case value
        when ::Struct, ::Data then flatten(value.to_h, under:, depth:)
        when ::Hash then value.empty? ? [[under, EMPTY]] : flatten_fields(value, under:, depth:)
        else [[under, cell_for(value)]]
        end
      end

      def flatten_fields(hash, under:, depth:)
        raise Error, "item nests hashes or arrays more than #{MAX_DEPTH} deep" if depth > MAX_DEPTH

        verify_names(hash.keys)
        hash.flat_map { |key, inner| flatten(inner, under: :"#{under}.#{key}", depth: depth + 1) }
      end

      def cell_for(value)
        case value
        when ::Hash then value.empty? ? EMPTY : generate_json(value)
        when ::Array, ::Set, ::Struct, ::Data then generate_json(value)
        else value
        end
      end

      def generate_json(value)
        begin
          prepared_value = prepare_json(value, depth: 1)
          ::JSON.generate(prepared_value)
        rescue ::JSON::GeneratorError => e
          raise Error, "item #{object.inspect} cannot be written as JSON: #{e.message}"
        end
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
    private_constant :Item
  end
end
