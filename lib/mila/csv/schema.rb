require "csv"

module Mila
  module CSV
    # Schema is the fields of the first record, by which a later record that has the same ones is written without
    # being read field by field.
    class Schema # :nodoc:
      def initialize(first)
        @record_class = first.object.class
        @names = names_of(first.object)
        @flat = first.shape == :record && first.field_names == @names.map { :"#{it}" }
      end

      # Returns the values of `object` in the order of the columns, or nil when it has to be read field by field:
      # when its fields are not the first record's, or one of them holds something nested.
      def values_of(object)
        return unless @flat && object.instance_of?(@record_class) && names_of(object) == @names

        values = read_values(object)
        values unless values.any? { it in ::Hash | ::Array | ::Set | ::Struct | ::Data | ::CSV::Row }
      end

      private

      def names_of(object)
        case object
        in ::Hash then object.keys
        in ::CSV::Row then object.headers
        in ::Struct | ::Data then object.members
        else []
        end
      end

      def read_values(object)
        case object
        in ::Hash then object.values
        in ::CSV::Row then object.fields
        else object.to_h.values
        end
      end
    end
    private_constant :Schema
  end
end
