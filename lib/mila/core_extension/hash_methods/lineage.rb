module Mila
  module CoreExtension
    module HashMethods
      # Lineage is the line of hashes and arrays from the top of a nested structure down to where a walk has
      # reached. The first one entered is the top. Entering a hash or array already in the line raises CycleError,
      # naming the keys that lead to it.
      #
      # ```
      # inner = { b: 1 }
      # outer = { a: inner }
      # inner[:c] = outer
      # lineage = Lineage.new
      # lineage.enter(outer)
      # lineage.enter(inner)
      # lineage.enter(outer) # raises CycleError: [:a, :c] refers back to a hash or array that contains it
      # ```
      #
      class Lineage
        def initialize
          @ancestors = Set.new.compare_by_identity
        end

        # Adds the value to the line when it is a hash or array, and ignores any other value. Raises CycleError
        # when the value is already in the line.
        #
        # ```
        # cyclic = {}
        # cyclic[:a] = cyclic
        # lineage = Lineage.new
        # lineage.enter(cyclic)
        # lineage.enter(cyclic) # raises CycleError: [:a] refers back to a hash or array that contains it
        # lineage.enter(1)      # => nil
        # ```
        def enter(value)
          case value
          when ::Hash, ::Array
            verify_outside(value)
            @ancestors.add(value)
            nil
          end
        end

        # Raises CycleError when the value is in the line.
        #
        # ```
        # cyclic = [1]
        # cyclic << cyclic
        # lineage = Lineage.new
        # lineage.enter(cyclic)
        # lineage.verify_outside([2])       # => nil
        # lineage.verify_outside(cyclic[1]) # raises CycleError: [1] refers back to a hash or array that contains it
        # ```
        def verify_outside(value)
          return unless @ancestors.include?(value)

          raise CycleError, "#{trace(value).inspect} refers back to a hash or array that contains it"
        end

        # Takes the value, the last one entered, off the line again.
        #
        # ```
        # list = [1]
        # lineage = Lineage.new
        # lineage.enter(list)
        # lineage.leave(list) # => nil
        # ```
        def leave(value)
          case value
          when ::Hash, ::Array
            @ancestors.delete(value)
            nil
          end
        end

        private

        def trace(value)
          (@ancestors.to_a << value).each_cons(2).map { |parent, child| Branch.find_key(parent, value: child) }
        end
      end
    end
  end
end
