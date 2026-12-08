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
      # Returns the array as a CSV string, or as one CSV line when its items have no fields.
      #
      # ```
      # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
      # [1, 20].to_csv                # => "1,20\n"
      # [1, 20].to_csv(col_sep: ";")  # => "1;20\n"
      # [].to_csv                     # => ""
      # ```
      def to_csv(headers: true, col_sep: ",")
        return ::CSV.generate_line(self, col_sep:) unless empty? || Record.new(first).fields?

        to_csv_document(headers:, col_sep:).to_s
      end
    end
  end
end
