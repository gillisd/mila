module Mila
  module CSV
    module Setup
      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend EnumerableMethods
    end
  end
end
