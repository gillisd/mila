require "csv"

module Mila
  module CSV
    # Schema is the fields of the first record, by which a later record that has the same ones is written without
    # being read field by field.
    class Schema # :nodoc:
      def initialize(first)
        object = first.object
        @record_class = object.class
        @names = names_of(object)
        @flat = first.shape == :record && first.field_names == member_names_of(object).map { :"#{it}" }
      end

      # Returns the values of `object` in the order of the columns, or nil when it has to be read field by field:
      # when its fields are not the first record's, or one of them holds something nested. Everything that nests
      # is an Enumerable or a data object; a range is taken for one too, and is then written as it would be.
      def values_of(object)
        return unless @flat && object.instance_of?(@record_class) && names_of(object) == @names

        values = read_values(object)
        values unless values.any?(::Enumerable) || values.any?(::Data)
      end

      private

      # Returns the names that tell one record of a class from another: none for a struct or a data object, which
      # has those of its class.
      def names_of(object)
        case object
        in ::Hash then object.keys
        in ::CSV::Row then object.headers
        else nil
        end
      end

      def member_names_of(object)
        object.respond_to?(:members) ? object.members : names_of(object).to_a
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
