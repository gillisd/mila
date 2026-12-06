module Mila
  module CSV
    module Refinements
      ##
      # Adds EnumerableMethods to enumerables wherever this refinement is used.
      module Enumerable
        refine ::Enumerable do
          import_methods EnumerableMethods
        end

        refine ::Array do
          import_methods EnumerableMethods
        end
      end
    end
  end
end
