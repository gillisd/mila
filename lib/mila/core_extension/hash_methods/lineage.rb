module Mila
  module CoreExtension
    module HashMethods
      # Lineage is the line of hashes and arrays from the top of a nested structure down to where a walk has
      # reached, with the key or index the walk followed into each. The first one entered is the top, and its key
      # is not part of the path. Entering a hash or array already in the line raises CycleError, naming the keys
      # that lead to it.
      #
      # ```
      # inner = { b: 1 }
      # outer = { a: inner }
      # inner[:c] = outer
      # lineage = Lineage.new
      # lineage.enter(outer, key: nil)
      # lineage.enter(inner, key: :a)
      # lineage.enter(outer, key: :c) # raises CycleError: [:a, :c] refers back to a hash or array that contains it
      # ```
      #
      class Lineage
        def initialize
          @line = []
          @inside = Set.new.compare_by_identity
          @keys = []
        end

        # Adds the value, reached under `key`, to the line when it is a hash or array, and ignores any other
        # value. Raises CycleError when the value is already in the line.
        #
        # ```
        # lineage = Lineage.new
        # lineage.enter({ a: 1 }, key: nil) # => nil
        # lineage.enter(1, key: :b)         # => nil
        # ```
        def enter(value, key:)
          case value
          when ::Hash, ::Array
            verify_outside(value, key:)
            @line.push(value)
            @inside.add(value)
            @keys.push(key)
          end
          nil
        end

        # Raises CycleError when the value, reached under `key`, is already in the line.
        #
        # ```
        # cyclic = [1]
        # cyclic << cyclic
        # lineage = Lineage.new
        # lineage.enter(cyclic, key: nil)
        # lineage.verify_outside([2], key: 0)    # => nil
        # lineage.verify_outside(cyclic, key: 1) # raises CycleError: [1] refers back to ...
        # ```
        def verify_outside(value, key:)
          return unless @inside.include?(value)

          raise CycleError, "#{(@keys.drop(1) << key).inspect} refers back to a hash or array that contains it"
        end

        # Takes the value off the line again when it is the hash or array entered last, and ignores any other
        # value.
        #
        # ```
        # list = [1]
        # lineage = Lineage.new
        # lineage.enter(list, key: nil)
        # lineage.leave(list) # => nil
        # ```
        def leave(value)
          return unless @line.last.equal?(value)

          @inside.delete(@line.pop)
          @keys.pop
          nil
        end
      end
    end
  end
end
