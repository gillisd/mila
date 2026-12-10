module Mila
  module CoreExtension
    module HashMethods
      # DeepCopy copies objects all the way down for `deep_dup`, as Active Support's `deep_dup` does, and raises
      # CycleError for a hash or array that contains itself.
      #
      # ```
      # original = { a: ["b"] }
      # copy = DeepCopy.copy(original)
      # copy[:a] << "c"
      # original # => {a: ["b"]}
      # ```
      #
      class DeepCopy
        # Returns a deep copy of the object. Hashes and arrays are copied all the way down and other objects
        # with `dup`. Named classes and modules, singleton classes and methods come back as they are, as in
        # Active Support. A hash that compares keys by identity keeps its keys, so they still find their values.
        #
        # ```
        # DeepCopy.copy({ a: [{ b: "c" }] })        # => {a: [{b: "c"}]}
        # DeepCopy.copy(String)                     # => String
        # DeepCopy.copy(Object.new.singleton_class) # => #<Class:#<Object:0x...>>, the same class
        # ```
        def self.copy(object)
          new.copy(object)
        end
        private_class_method :new

        def initialize
          @lineage = Lineage.new
        end

        # Returns a deep copy of the object, for `DeepCopy.copy`, which makes a new DeepCopy for every copy.
        def copy(object)
          case object
          when ::Hash then copy_hash(@lineage.enter(object)).tap { @lineage.leave }
          when ::Array then @lineage.enter(object).map { copy(it) }.tap { @lineage.leave }
          else copy_leaf(object)
          end
        end

        private

        def copy_hash(hash)
          result = hash.dup.clear
          hash.each_pair { |key, value| result[copy_key(key, from: hash)] = copy(value) }
          result
        end

        def copy_key(key, from:)
          from.compare_by_identity? || key.is_a?(::String) || key.is_a?(::Symbol) ? key : copy(key)
        end

        def copy_leaf(object)
          uncopyable?(object) ? object : object.dup
        end

        def uncopyable?(object)
          case object
          when ::Method, ::UnboundMethod then true
          when ::Module then object.singleton_class? || !object.name.nil?
          else false
          end
        end
      end
    end
  end
end
