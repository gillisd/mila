module Mila
  module CoreExtension
    module HashMethods
      # Lineage is the line of hashes and arrays from the top of a nested structure down to where a walk has
      # reached. The first one entered is the top. Entering a hash or array that is already in the line raises
      # CycleError, naming the keys that lead from the top to it.
      #
      # A walk that knows the key it followed passes it; otherwise the key is found, only when a cycle is, by
      # looking for each hash or array in the `view` of the one above it: the hash or array itself, or a copy the
      # walk takes before a block can change the original.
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
        UNNAMED = Object.new.freeze
        private_constant :UNNAMED

        def initialize
          @line = []
          @inside = Set.new.compare_by_identity
          @keys = []
          @views = []
        end

        # Adds the value, reached under `key` when the walk knows it, to the line when it is a hash or array, and
        # ignores any other value. Returns the value.
        #
        # ```
        # lineage = Lineage.new
        # lineage.enter({ a: 1 })     # => {a: 1}
        # lineage.enter(1, key: :b)   # => 1
        # ```
        def enter(value, key: UNNAMED)
          case value
          when ::Hash, ::Array then push(value, key:, view: value)
          end
          value
        end

        # Adds the hash or array to the line and returns a shallow copy of it for the walk to go through, so a
        # block that changes the original cannot hide where the walk has been.
        #
        # ```
        # list = [1]
        # copy = Lineage.new.enter_copy(list)
        # copy          # => [1]
        # copy.equal?(list) # => false
        # ```
        def enter_copy(branch)
          push(branch, key: UNNAMED, view: branch.dup)
        end

        # Raises CycleError when the value, reached under `key`, is already in the line.
        #
        # ```
        # cyclic = [1]
        # cyclic << cyclic
        # lineage = Lineage.new
        # lineage.enter(cyclic)
        # lineage.verify_outside([2])    # => nil
        # lineage.verify_outside(cyclic) # raises CycleError: [1] refers back to a hash or array that contains it
        # ```
        def verify_outside(value, key: UNNAMED)
          return unless @inside.include?(value)

          raise CycleError, "#{trace(value, key:).inspect} refers back to a hash or array that contains it"
        end

        # Takes the hash or array entered last off the line again; with nothing in the line, does nothing.
        #
        # ```
        # lineage = Lineage.new
        # lineage.enter([1])
        # lineage.leave # => nil
        # ```
        def leave
          @inside.delete(@line.pop)
          @keys.pop
          @views.pop
          nil
        end

        private

        def push(branch, key:, view:)
          verify_outside(branch, key:)
          @line.push(branch)
          @inside.add(branch)
          @keys.push(key)
          @views.push(view)
          view
        end

        def trace(value, key:)
          line = @line + [value]
          names = @keys.drop(1) << key
          names.each_with_index.map do |name, index|
            name.equal?(UNNAMED) ? Branch.find_key(@views[index], value: line[index + 1]) : name
          end
        end
      end
    end
  end
end
