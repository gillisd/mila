module Mila
  module CoreExtension
    module HashMethods
      # DeepWalk descends through an object that may be a hash, an array or a leaf, into every nested hash
      # and array, for the `deep_` methods of HashMethods. Every hash it rebuilds keeps its own class, default
      # and default proc.
      #
      # ```
      # DeepWalk.transform_keys({ a: [{ b: 1 }] }, &:to_s)    # => {"a" => [{"b" => 1}]}
      # DeepWalk.transform_values({ a: [1, 2] }) { it * 10 } # => {a: [10, 20]}
      # ```
      #
      module DeepWalk
        # Returns a copy of the object with every hash key converted by the block.
        #
        # ```
        # DeepWalk.transform_keys({ a: { b: 1 } }, &:to_s) # => {"a" => {"b" => 1}}
        # ```
        def self.transform_keys(object, &)
          case object
          when ::Hash then rebuild(object) { |key, value| [yield(key), transform_keys(value, &)] }
          when ::Array then object.map { transform_keys(it, &) }
          else object
          end
        end

        # Converts every hash key inside the object with the block, in place. Where two keys convert to the
        # same key, the later one wins, as with `transform_keys`.
        #
        # ```
        # hash = { a: [{ b: 1 }] }
        # DeepWalk.transform_keys!(hash, &:to_s)
        # hash # => {"a" => [{"b" => 1}]}
        # ```
        def self.transform_keys!(object, &)
          case object
          when ::Hash then object.replace(rebuild(object) { |key, value| [yield(key), transform_keys!(value, &)] })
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
          when ::Hash then rebuild(object) { |key, value| [key, transform_values(value, &)] }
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

        # Yields the key, value, path and parent of every entry below the object, parents first. A value the
        # block puts in `parent[key]` is the one walked next.
        #
        # ```
        # DeepWalk.traverse({ a: [1] }) { |key, value, path, parent| p [key, value, path] }
        # # [:a, [1], [:a]]
        # # [0, 1, [:a, 0]]
        # ```
        def self.traverse(object, &)
          walk(object, path: [], &)
        end

        # Returns an enumerator over the entries `traverse` yields for the object, because
        # `enum_for(:deep_traverse)` cannot see refinements.
        #
        # ```
        # DeepWalk.enumerate({ a: [1] }).map { |_, _, path, _| path } # => [[:a], [:a, 0]]
        # ```
        def self.enumerate(object)
          Enumerator.new do |yielder|
            traverse(object) { |*entry| yielder.yield(*entry) }
          end
        end

        def self.walk(object, path:, &block)
          list_keys(object).each do
            entry_path = path + [it]
            yield it, object[it], entry_path, object
            walk(object[it], path: entry_path, &block)
          end
        end

        def self.list_keys(object)
          case object
          when ::Hash then object.keys
          when ::Array then object.each_index.to_a
          else []
          end
        end

        def self.rebuild(hash)
          hash.each_with_object(hash.dup.clear) do |(key, value), result|
            new_key, new_value = yield(key, value)
            result[new_key] = new_value
          end
        end
        private_class_method :walk, :list_keys, :rebuild
      end
    end
  end
end
