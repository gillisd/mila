module Mila
  module CoreExtension
    module HashMethods
      # Lineage is the line of hashes and arrays from the top of a nested structure down to where a walk has
      # reached. The first one entered is the top. When the line holds the same hash or array twice it raises
      # CycleError, naming the keys that lead from the top to where the line first repeats.
      #
      # Looking for a repeat costs a pass over the line, so it happens each time the line grows to 64, 128, 256
      # and so on hashes and arrays: a cycle makes the line grow without end, so it is always found, and a walk
      # of ordinary depth pays nothing for it. A walk that knows the key it followed passes it; otherwise the key
      # is found, only when a cycle is, by looking for each hash or array in the `view` of the one above it: the
      # hash or array itself, or the copy the walk goes through when a block could change the original under it.
      #
      # ```
      # inner = { b: 1 }
      # outer = { a: inner }
      # inner[:c] = outer
      # lineage = Lineage.new
      # 32.times { lineage.enter(outer) && lineage.enter(inner) }
      # # raises CycleError: [:a, :c] refers back to a hash or array that contains it
      # ```
      #
      class Lineage
        UNNAMED = Object.new.freeze
        FIRST_CHECK = 64
        private_constant :UNNAMED, :FIRST_CHECK

        def initialize
          @line = []
          @keys = []
          @views = []
          @next_check = FIRST_CHECK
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
          return unless @line.any? { it.equal?(value) }

          push(value, key:, view: value)
          raise_cycle(@line.size - 1)
        end

        # Takes the hash or array entered last off the line again; with nothing in the line, does nothing.
        #
        # ```
        # lineage = Lineage.new
        # lineage.enter([1])
        # lineage.leave # => nil
        # ```
        def leave
          @line.pop
          @keys.pop
          @views.pop
          nil
        end

        private

        def push(branch, key:, view:)
          @line.push(branch)
          @keys.push(key)
          @views.push(view)
          verify_acyclic if @line.size >= @next_check
          view
        end

        def verify_acyclic
          @next_check *= 2
          seen = Set.new.compare_by_identity
          repeat = @line.index { !seen.add?(it) }
          raise_cycle(repeat) if repeat
        end

        def raise_cycle(repeat)
          raise CycleError, "#{trace(repeat).inspect} refers back to a hash or array that contains it"
        end

        def trace(repeat)
          (1..repeat).map do
            key = @keys[it]
            key.equal?(UNNAMED) ? Branch.find_key(@views[it - 1], value: @line[it]) : key
          end
        end
      end
    end
  end
end
