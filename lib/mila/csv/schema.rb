module Mila
  module CSV
    # Schema is the fields of the first item when it is a record, by which a later record that has the same ones is
    # written without being read field by field. It reads a record as Item does, so that what it writes is what
    # Item would.
    class Schema # :nodoc:
      # Names that are text are the same name exactly when they are equal. Other names can be equal and still be
      # written differently, as 0.0 and -0.0 are, so a record with any is read field by field.
      def initialize(first)
        names = first.own_names
        @names = names.map(&:dup).freeze
        @plain = names.all? { it in ::Symbol | ::String } && first.field_names == names.map(&:to_sym)
      end

      # Returns the values of the `pairs` of an object in the order of the columns, or nil when it has to be read
      # field by field: when it is no record, its fields are not the first record's, or one of them holds something
      # nested. Everything that nests is an Enumerable or a data object; a range is taken for one too, and is then
      # written as it would be.
      def values_from(pairs)
        return unless @plain && pairs

        names, values = pairs.transpose
        return unless @names.eql?(names)

        values unless values.any?(::Enumerable) || values.any?(::Data)
      end
    end
    private_constant :Schema
  end
end
