require "csv"

module Mila
  module CSV
    # ArrayMethods are the methods that `using Mila::CSV::Refinements::Enumerable` and Mila::CSV.extend_core!
    # add to `Array`, on top of EnumerableMethods.
    #
    # ```
    # using Mila::CSV::Refinements::Enumerable
    #
    # [[1, 20], [2, 35]].to_csv(headers: false) # => "1,20\n2,35\n"
    # [1, 20].to_csv                            # => "1,20\n"
    # ```
    #
    module ArrayMethods
      # Returns the array as a CSV string, or as one CSV line, taking any `CSV` option, when its items
      # have no fields.
      #
      # ```
      # [{ id: 1, total: 20 }].to_csv          # => "id,total\n1,20\n"
      # [1, 20].to_csv                         # => "1,20\n"
      # [1, 20].to_csv(col_sep: ";")           # => "1;20\n"
      # ["a", "b"].to_csv(force_quotes: true)  # => "\"a\",\"b\"\n"
      # [].to_csv                              # => ""
      # ```
      def to_csv(headers: true, **options)
        return ::CSV.generate_line(self, **options) unless empty? || Record.new(first).structured?

        to_csv_document(headers:, **options).to_s
      end
    end
  end
end
