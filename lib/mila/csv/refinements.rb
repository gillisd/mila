module Mila
  module CSV
    # Refinements holds the refinements that add CSV methods to collections.
    #
    # ```
    # using Mila::CSV::Refinements::Enumerable
    #
    # [[:id, :total], [1, 20]].to_csv # => "id,total\n1,20\n"
    # ```
    #
    module Refinements
      # Adds the methods of EnumerableMethods to every enumerable, and of ArrayMethods to every array,
      # in the file that uses it.
      #
      # ```
      # using Mila::CSV::Refinements::Enumerable
      #
      # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
      # Set[{ id: 1 }].to_csv         # => "id\n1\n"
      # [1, 20].to_csv                # => "1,20\n"
      # ```
      #
      module Enumerable
        refine ::Enumerable do
          import_methods EnumerableMethods
        end

        refine ::Array do
          import_methods ArrayMethods
        end
      end
    end
  end
end
