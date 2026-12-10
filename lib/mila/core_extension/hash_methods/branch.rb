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

        # Returns whether the hash holds the key object itself, as `list_keys` gives it, or the array has an element
        # at the index. A key changed since it went into the hash, which the hash can no longer look up, still
        # counts.
        #
        # ```
        # Branch.holds_key?({ a: nil }, key: :a) # => true
        # Branch.holds_key?([5], key: 1)         # => false
        # ```
        def self.holds_key?(branch, key:)
          case branch
          when ::Hash then !find_entry(branch, key:).nil?
          else key < branch.size
          end
        end

        # Returns the value under the key object itself, as `list_keys` gives it, or under the index. A key changed
        # since it went into the hash still finds its value; where it is in the hash twice, the later entry wins.
        #
        # ```
        # key = [1]
        # hash = { key => :v }
        # key << 2
        # Branch.fetch_value(hash, key:)     # => :v
        # Branch.fetch_value([5, 6], key: 1) # => 6
        # ```
        def self.fetch_value(branch, key:)
          case branch
          when ::Hash then find_entry(branch, key:)&.last
          else branch[key]
          end
        end

        # Returns whether the hash or array holds a hash or array under the key or index.
        #
        # ```
        # Branch.holds_branch?({ a: [1], b: 1 }, key: :a) # => true
        # Branch.holds_branch?({ a: [1], b: 1 }, key: :b) # => false
        # Branch.holds_branch?([1], key: 5)               # => false
        # ```
        def self.holds_branch?(branch, key:)
          case fetch_value(branch, key:)
          when ::Hash, ::Array then holds_key?(branch, key:)
          else false
          end
        end

        # Returns the object, when it is a hash or array, and every hash and array inside it, each once however
        # many paths lead to it, parents before their children. Raises CycleError when one of them contains a hash
        # or array it sits in.
        #
        # ```
        # Branch.list_from({ a: [1] })              # => [{a: [1]}, [1]]
        # Branch.list_from({ a: (s = [1]), b: s }) # => [{a: [1], b: [1]}, [1]]
        # Branch.list_from(1)                       # => []
        # ```
        def self.list_from(object)
          listed = {}.compare_by_identity
          stack = [[object, list_children(object)]]
          lineage = Lineage.new.tap { it.enter(object, key: nil) }
          case object
          when Branch then listed[object] = true
          end
          advance(stack, lineage:, listed:) until stack.empty?
          listed.keys
        end

        def self.find_entry(hash, key:)
          hash.to_a.rfind { |held, _| held.equal?(key) }
        end

        def self.advance(stack, lineage:, listed:)
          _, children = stack.last
          return lineage.leave(stack.pop.first) if children.empty?

          key, child = children.pop
          return lineage.verify_outside(child, key:) if listed.key?(child)

          lineage.enter(child, key:)
          listed[child] = true
          stack.push([child, list_children(child)])
        end

        def self.list_children(object)
          pairs = case object
                  when ::Hash then object.to_a
                  when ::Array then object.each_with_index.map { |value, index| [index, value] }
                  else []
                  end
          pairs.select { |_, value| branch_value?(value) }
        end

        def self.branch_value?(value)
          case value
          when ::Hash, ::Array then true
          else false
          end
        end

        private_class_method :find_entry, :advance, :list_children, :branch_value?
      end
    end
  end
end
