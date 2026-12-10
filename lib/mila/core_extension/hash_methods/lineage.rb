module Mila
  module CoreExtension
    module HashMethods
      # Lineage is the line of hashes and arrays from the top of a nested structure down to where a walk has
      # reached, with the keys that lead there. Following a hash or array already in the line raises CycleError.
      #
      # ```
      # inner = { b: 1 }
      # lineage = Lineage.new({ a: inner })
      # lineage.follow(inner, key: :a) { lineage.path } # => [:a]
      # ```
      #
      class Lineage
        def initialize(root)
          @path = []
          @ancestors = Set.new.compare_by_identity
          @ancestors.add(root)
        end

        # Returns the keys from the top down to the current hash or array.
        #
        # ```
        # Lineage.new({}).path # => []
        # ```
        def path
          @path.dup
        end

        # Yields with the value added to the line under `key`, when the value is a hash or array, and returns what
        # the block returns. Raises CycleError when the value is already in the line.
        #
        # ```
        # cyclic = {}
        # cyclic[:a] = cyclic
        # Lineage.new(cyclic).follow(cyclic, key: :a) { nil } # raises CycleError: [:a] refers back to ...
        # Lineage.new({}).follow(1, key: :a) { :leaf }        # => :leaf
        # ```
        def follow(value, key:, &)
          case value
          when ::Hash, ::Array then enter(value, key:, &)
          else yield
          end
        end

        # Returns a copy of the hash or array with each value replaced by what the block returns for it, following
        # each value under its key or index.
        #
        # ```
        # Lineage.new([1, [2]]).follow_values([1, [2]]) { it.is_a?(Integer) ? it * 10 : it } # => [10, [2]]
        # ```
        def follow_values(branch)
          case branch
          when ::Hash
            branch.dup.tap do |copy|
              copy.each_pair { |key, value| copy[key] = follow(value, key:) { yield value } }
            end
          else branch.each_with_index.map { |value, index| follow(value, key: index) { yield value } }
          end
        end

        private

        def enter(branch, key:)
          @path.push(key)
          if @ancestors.include?(branch)
            raise CycleError, "#{@path.inspect} refers back to a hash or array that contains it"
          end

          @ancestors.add(branch)
          yield.tap do
            @ancestors.delete(branch)
            @path.pop
          end
        end
      end
    end
  end
end
