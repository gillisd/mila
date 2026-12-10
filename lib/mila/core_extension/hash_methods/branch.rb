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

        # Returns whether the hash or array holds a hash or array under the key or index.
        #
        # ```
        # Branch.holds_branch?({ a: [1], b: 1 }, key: :a) # => true
        # Branch.holds_branch?({ a: [1], b: 1 }, key: :b) # => false
        # Branch.holds_branch?([1], key: 5)               # => false
        # ```
        def self.holds_branch?(branch, key:)
          case branch[key]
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
          lineage = Lineage.new.tap { it.enter(object) }
          case object
          when Branch then listed[object] = true
          end
          advance(stack, lineage:, listed:) until stack.empty?
          listed.keys
        end

        # Returns the key or index under which the hash or array holds that very value, failing that the key that
        # is that very value, or else nil.
        #
        # ```
        # inner = [1]
        # Branch.find_key({ a: [1], b: inner }, value: inner) # => :b
        # Branch.find_key([0, inner], value: inner)           # => 1
        # ```
        def self.find_key(branch, value:)
          case branch
          when ::Hash
            holding = branch.find { |_, held| held.equal?(value) }
            holding ? holding.first : branch.each_key.find { it.equal?(value) }
          else branch.index { it.equal?(value) }
          end
        end

        def self.advance(stack, lineage:, listed:)
          _, children = stack.last
          return lineage.leave.tap { stack.pop } if children.empty?

          child = children.pop
          return lineage.verify_outside(child) if listed.key?(child)

          lineage.enter(child)
          listed[child] = true
          stack.push([child, list_children(child)])
        end

        def self.list_children(object)
          values = case object
                   when ::Hash then object.values
                   when ::Array then object
                   else []
                   end
          values.grep(::Hash).concat(values.grep(::Array))
        end

        private_class_method :advance, :list_children
      end
    end
  end
end
