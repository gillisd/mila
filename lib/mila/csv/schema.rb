require "csv"

module Mila
  module CSV
    # Schema is the fields of the first item when it is a record, by which a later record that has the same ones is
    # written without being read field by field.
    class Schema # :nodoc:
      # A member of a struct can be called `class`.
      CLASS_OF = ::Kernel.instance_method(:class)
      BUILT_IN_RECORD_CLASSES = [::Hash, ::Struct, ::Data].freeze
      private_constant :CLASS_OF, :BUILT_IN_RECORD_CLASSES

      def initialize(first)
        object = first.object
        @record_class = CLASS_OF.bind_call(object)
        @names = names_of(object)
        @plain = read_as_built? && first.field_names == @names.map { :"#{it}" }
      end

      # Returns the values of `object` in the order of the columns, or nil when it has to be read field by field:
      # when its fields are not the first record's, or one of them holds something nested. Everything that nests
      # is an Enumerable or a data object; a range is taken for one too, and is then written as it would be.
      def values_of(object)
        return unless @plain && same_fields?(object)

        values = read_values(object)
        values unless values.any?(::Enumerable) || values.any?(::Data)
      end

      private

      # Returns the names of the first record's own fields, before any nested in them are flattened.
      def names_of(object)
        case object
        in ::Hash then object.keys
        in ::CSV::Row then object.headers
        else @record_class.members
        end
      end

      def read_values(object)
        case object
        in ::Hash then object.values
        in ::CSV::Row then object.fields
        else object.to_h.values
        end
      end

      # Returns whether records of the class give their fields as Ruby does, so that the values of one are
      # those of its fields, in their order. A class with a `to_h` of its own may leave fields out or change them.
      def read_as_built?
        return true if @record_class <= ::CSV::Row

        owner = @record_class.instance_method(:to_h).owner
        BUILT_IN_RECORD_CLASSES.include?(owner)
      end

      # Returns whether `object` has the fields of the first record, by the same names. A struct or a data object
      # has those of its class; the keys of a hash and the headers of a row can be equal and still be named
      # differently, as 1 and 1.0 are.
      def same_fields?(object)
        return false unless object.instance_of?(@record_class)

        case object
        in ::Hash then object.keys.eql?(@names)
        in ::CSV::Row then object.headers.eql?(@names)
        else true
        end
      end
    end
    private_constant :Schema
  end
end
