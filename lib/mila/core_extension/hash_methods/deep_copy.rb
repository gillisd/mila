module Mila
  module CoreExtension
    module HashMethods
      # DeepCopy copies objects all the way down for `deep_dup`, as Active Support's `deep_dup` does.
      #
      # ```
      # original = { a: ["b"] }
      # copy = DeepCopy.copy(original)
      # copy[:a] << "c"
      # original # => {a: ["b"]}
      # ```
      #
      module DeepCopy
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
          Branch.verify_acyclic(object)
          duplicate(object)
        end

        def self.duplicate(object)
          case object
          when ::Hash then copy_hash(object)
          when ::Array then object.map { duplicate(it) }
          else copy_leaf(object)
          end
        end

        def self.copy_hash(hash)
          hash.each_pair.with_object(hash.dup.clear) do |(key, value), copy|
            copy[hash.compare_by_identity? ? key : copy_key(key)] = duplicate(value)
          end
        end

        def self.copy_key(key)
          key.is_a?(::String) || key.is_a?(::Symbol) ? key : duplicate(key)
        end

        def self.copy_leaf(object)
          uncopyable?(object) ? object : object.dup
        end

        def self.uncopyable?(object)
          case object
          when ::Method, ::UnboundMethod then true
          when ::Module then object.singleton_class? || !object.name.nil?
          else false
          end
        end
        private_class_method :duplicate, :copy_hash, :copy_key, :copy_leaf, :uncopyable?
      end
    end
  end
end
