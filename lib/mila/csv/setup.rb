module Mila
  module CSV
    ##
    # Adds EnumerableMethods to every enumerable, process wide. Referencing
    # this module is what installs them; it is never loaded eagerly.
    module Setup
      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend EnumerableMethods
    end
  end
end
