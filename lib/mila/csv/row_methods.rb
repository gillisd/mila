module Mila
  module CSV
    # RowMethods keep `CSV::Row` writing as the csv gem does, once `require "mila/core_extension/csv"` has replaced
    # the `Array#to_csv` it writes its fields with.
    module RowMethods # :nodoc:
      def to_csv(**options)
        ::CSV.generate_line(fields, **options)
      end

      def to_s(**options)
        to_csv(**options)
      end
    end
  end
end
