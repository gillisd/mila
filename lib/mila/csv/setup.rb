module Mila
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, and of ArrayMethods to every array,
    # everywhere, without `using`.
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
      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend ArrayMethods
    end
  end
end
