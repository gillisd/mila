module Mila
  module CoreExtension
    module HashMethods
      # DeepWalk descends through an object that may be a hash, an array or a leaf, into every nested hash
      # and array, for the `deep_` methods of HashMethods.
      #
      # ```
      # DeepWalk.transform_keys({ a: [{ b: 1 }] }, into: Hash, &:to_s) # => {"a" => [{"b" => 1}]}
      # DeepWalk.transform_values({ a: [1, 2] }) { it * 10 }           # => {a: [10, 20]}
      # ```
      #
      module DeepWalk
        # Returns a copy of the object with every hash key converted by the block, rebuilding each hash as an
        # instance of `into`.
        #
        # ```
        # DeepWalk.transform_keys({ a: { b: 1 } }, into: Hash, &:to_s) # => {"a" => {"b" => 1}}
        # ```
        def self.transform_keys(object, into:, &block)
          case object
          when ::Hash then rebuild_hash(object, into:, &block)
          when ::Array then object.map { transform_keys(it, into:, &block) }
          else object
          end
        end

        # Converts every hash key inside the object with the block, in place.
        #
        # ```
        # hash = { a: [{ b: 1 }] }
        # DeepWalk.transform_keys!(hash, &:to_s)
        # hash # => {"a" => [{"b" => 1}]}
        # ```
        def self.transform_keys!(object, &)
          case object
          when ::Hash then rekey_hash!(object, &)
          when ::Array then object.map! { transform_keys!(it, &) }
          else object
          end
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # DeepWalk.transform_values({ a: [1, { b: 2 }] }) { it * 10 } # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values(object, &)
          case object
          when ::Hash then object.transform_values { transform_values(it, &) }
          when ::Array then object.map { transform_values(it, &) }
          else yield(object)
          end
        end

        # Converts every leaf value inside the object with the block, in place.
        #
        # ```
        # hash = { a: [1, { b: 2 }] }
        # DeepWalk.transform_values!(hash) { it * 10 }
        # hash # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values!(object, &)
          case object
          when ::Hash then object.transform_values! { transform_values!(it, &) }
          when ::Array then object.map! { transform_values!(it, &) }
          else yield(object)
          end
        end

        # Yields the key, value, path and parent of every entry below the object, parents first. `path` is the
        # path of the object itself.
        #
        # ```
        # DeepWalk.traverse({ a: [1] }) { |key, value, path, parent| p [key, value, path] }
        # # [:a, [1], [:a]]
        # # [0, 1, [:a, 0]]
        # ```
        def self.traverse(object, path: [], &block)
          list_entries(object).each do |key, value|
            entry_path = path + [key]
            yield key, value, entry_path, object
            traverse(value, path: entry_path, &block)
          end
        end

        # Returns an enumerator over the entries `traverse` yields for the object. Unlike `enum_for`, it reaches
        # the walk without calling a refined method.
        #
        # ```
        # DeepWalk.enumerate({ a: [1] }).map { |_, _, path, _| path } # => [[:a], [:a, 0]]
        # ```
        def self.enumerate(object)
          Enumerator.new do |yielder|
            traverse(object) { |*entry| yielder.yield(*entry) }
          end
        end

        def self.list_entries(object)
          case object
          when ::Hash then object.to_a
          when ::Array then object.each_with_index.map { |value, index| [index, value] }
          else []
          end
        end

        def self.rebuild_hash(hash, into:, &block)
          hash.each_with_object(into.new) do |(key, value), result|
            result[yield(key)] = transform_keys(value, into:, &block)
          end
        end

        def self.rekey_hash!(hash, &)
          hash.keys.each do
            value = hash.delete(it)
            hash[yield(it)] = transform_keys!(value, &)
          end
          hash
        end
        private_class_method :list_entries, :rebuild_hash, :rekey_hash!
      end
    end
  end
end
