module Mila
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, everywhere, without `using`.
    #
    # ```
    # Mila::CSV::Setup
    #
    # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
    # ```
    #
    module Setup
      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend EnumerableMethods
    end
  end
end
