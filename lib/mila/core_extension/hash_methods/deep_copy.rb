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
        # Returns a deep copy of the object. Hashes and arrays are copied all the way down, other objects are
        # duplicated with `dup`, and named classes and modules, along with anything that refuses `dup`, come
        # back as they are.
        #
        # ```
        # DeepCopy.copy({ a: [{ b: "c" }] }) # => {a: [{b: "c"}]}
        # DeepCopy.copy(String)              # => String
        # DeepCopy.copy(method(:puts))       # => #<Method: Object(Kernel)#puts(*)>
        # ```
        def self.copy(object)
          case object
          when ::Hash then copy_hash(object)
          when ::Array then object.map { copy(it) }
          else copy_leaf(object)
          end
        end

        def self.copy_hash(hash)
          hash.dup.tap do |result|
            hash.each_pair do |key, value|
              copied_key = copy_key(key)
              result.delete(key) unless copied_key.equal?(key)
              result[copied_key] = copy(value)
            end
          end
        end

        def self.copy_key(key)
          key.is_a?(::String) || key.is_a?(::Symbol) ? key : copy(key)
        end

        def self.copy_leaf(object)
          return object if object.is_a?(::Module) && object.name

          object.dup
        rescue TypeError
          object
        end
        private_class_method :copy_hash, :copy_key, :copy_leaf
      end
    end
  end
end
