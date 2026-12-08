module Mila
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, everywhere, without `using`.
    #
    # ```
    # Mila::CSV::Setup
    #
    # [{ id: 1, total: 20 }].to_csv              # => "id,total\n1,20\n"
    # [1, 20].to_csv                             # => "1,20\n"
    # [{ id: 1, total: 20 }].to_csv_table.to_csv # => "id,total\n1,20\n"
    # ```
    #
    module Setup
      # ArrayMethods are the methods that Setup adds to `Array`.
      #
      # ```
      # Mila::CSV::Setup
      #
      # [[1, 20], [2, 35]].to_csv(headers: false) # => "1,20\n2,35\n"
      # [1, 20].to_csv                            # => "1,20\n"
      # ```
      #
      module ArrayMethods
        include EnumerableMethods

        # Returns the array as a CSV string, or as one CSV line when its items have no fields.
        #
        # ```
        # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
        # [1, 20].to_csv                # => "1,20\n"
        # [1, 20].to_csv(col_sep: ";")  # => "1;20\n"
        # [].to_csv                     # => ""
        # ```
        def to_csv(**)
          return super if empty? || Record.new(first).fields?

          ::CSV.generate_line(self, **)
        end
      end

      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend ArrayMethods
    end
  end
end
