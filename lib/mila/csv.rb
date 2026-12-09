module Mila
  # CSV writes collections of hashes, arrays, structs, data objects or CSV rows as CSV.
  #
  # ```
  # using Mila::CSV::Refinements::Enumerable
  #
  # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
  # ```
  #
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, and of ArrayMethods to every array,
    # everywhere, without `using`. Calling it again changes nothing.
    #
    # ```
    # Mila::CSV.extend_core!
    #
    # [{ id: 1, total: 20 }].to_csv              # => "id,total\n1,20\n"
    # [1, 20].to_csv                             # => "1,20\n"
    # [{ id: 1, total: 20 }].to_csv_table.to_csv # => "id,total\n1,20\n"
    # ```
    def self.extend_core!
      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend ArrayMethods
    end
  end
end
