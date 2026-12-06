module Mila
  module CSV
    module Refinements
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
