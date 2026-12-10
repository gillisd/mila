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

        # Returns the object, when it is a hash or array, and every hash and array inside it, parents first.
        #
        # ```
        # Branch.list_from({ a: [1] }) # => [{a: [1]}, [1]]
        # Branch.list_from(1)          # => []
        # ```
        def self.list_from(object)
          case object
          when Branch then [object] + list_keys(object).flat_map { list_from(object[it]) }
          else []
          end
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
          verify_below(object, path: [], ancestors: Set.new.compare_by_identity.add(object))
          nil
        end

        def self.verify_below(branch, path:, ancestors:)
          list_keys(branch).each do
            case branch[it]
            when Branch
              raise CycleError, "#{(path + [it]).inspect} refers back to a hash or array that contains it" if
                ancestors.include?(branch[it])

              verify_below(branch[it], path: path + [it], ancestors: ancestors.dup.add(branch[it]))
            end
          end
        end
        private_class_method :verify_below
      end
    end
  end
end
