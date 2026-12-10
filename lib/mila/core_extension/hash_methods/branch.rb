module Mila
  module CoreExtension
    module HashMethods
      # Branch answers questions about a hash or array inside a nested structure, for DeepWalk and
      # DeepTransform. Anything else is a leaf.
      #
      # ```
      # Branch === [1]                   # => true
      # Branch.list_keys({ a: 1, b: 2 })  # => [:a, :b]
      # Branch.list_from({ a: [1] }).size # => 2
      # ```
      #
      module Branch
        # Returns whether the object is a hash or an array, so that `case object when Branch` picks out both.
        #
        # ```
        # Branch === { a: 1 } # => true
        # Branch === "a"      # => false
        # ```
        def self.===(object)
          case object
          when ::Hash, ::Array then true
          else false
          end
        end

        # Returns the keys of a hash, the indexes of an array, and nothing for a leaf.
        #
        # ```
        # Branch.list_keys({ a: 1 }) # => [:a]
        # Branch.list_keys([5, 6])   # => [0, 1]
        # Branch.list_keys(1)        # => []
        # ```
        def self.list_keys(object)
          case object
          when ::Hash then object.keys
          when ::Array then object.each_index.to_a
          else []
          end
        end

        # Returns whether the hash has the key, or the array has an element at the index.
        #
        # ```
        # Branch.holds_key?({ a: nil }, key: :a) # => true
        # Branch.holds_key?([5], key: 1)         # => false
        # ```
        def self.holds_key?(branch, key:)
          branch.is_a?(::Hash) ? branch.key?(key) : key < branch.size
        end

        # Returns the object, when it is a hash or array, and every hash and array inside it, parents first and
        # each once, however many paths lead to it.
        #
        # ```
        # Branch.list_from({ a: [1] })              # => [{a: [1]}, [1]]
        # Branch.list_from({ a: (s = [1]), b: s }) # => [{a: [1], b: [1]}, [1]]
        # Branch.list_from(1)                       # => []
        # ```
        def self.list_from(object)
          gather(object, into: {}.compare_by_identity).keys
        end

        # Raises CycleError when a hash or array inside the object contains one of the hashes or arrays it sits
        # in. The same hash or array reached by two paths is fine.
        #
        # ```
        # shared = { x: 1 }
        # Branch.verify_acyclic({ a: shared, b: [shared] }) # => nil
        #
        # cyclic = {}
        # cyclic[:a] = cyclic
        # Branch.verify_acyclic(cyclic) # raises CycleError: [:a] refers back to a hash or array that contains it
        # ```
        def self.verify_acyclic(object)
          verify_below(object, lineage: Lineage.new(object), finished: Set.new.compare_by_identity)
          nil
        end

        def self.gather(object, into:)
          case object
          when Branch
            unless into.key?(object)
              into[object] = true
              list_keys(object).each { gather(object[it], into:) }
            end
          end
          into
        end

        def self.verify_below(branch, lineage:, finished:)
          list_keys(branch).each do
            case branch[it]
            when Branch then verify_entry(branch[it], key: it, lineage:, finished:)
            end
          end
        end

        def self.verify_entry(value, key:, lineage:, finished:)
          return if finished.include?(value)

          lineage.follow(value, key:) { verify_below(value, lineage:, finished:) }
          finished.add(value)
        end
        private_class_method :gather, :verify_below, :verify_entry
      end
    end
  end
end
