module Mila
  module CoreExtension
    module HashMethods
      # DeepWalk descends through an object that may be a hash, an array or a leaf, into every nested hash
      # and array, for the `deep_` methods of HashMethods. Every hash it builds keeps the class, default and
      # default proc of the hash it came from.
      #
      # ```
      # DeepWalk.transform_keys({ a: [{ b: 1 }] }, &:to_s)    # => {"a" => [{"b" => 1}]}
      # DeepWalk.transform_values({ a: [1, 2] }) { it * 10 } # => {a: [10, 20]}
      # ```
      #
      module DeepWalk
        # Returns a copy of the object with every hash key converted by the block. Like `Hash#transform_keys`,
        # the copies compare keys by equality even where the original compares them by identity.
        #
        # ```
        # DeepWalk.transform_keys({ a: { b: 1 } }, &:to_s) # => {"a" => {"b" => 1}}
        # ```
        def self.transform_keys(object, &)
          case object
          when ::Hash
            object.each_with_object(build_empty(object)) do |(key, value), copy|
              copy[yield(key)] = transform_keys(value, &)
            end
          when ::Array then object.map { transform_keys(it, &) }
          else object
          end
        end

        # Converts every hash key inside the object with the block, in place, and returns the object. The block
        # runs for every key before any hash changes, so nothing changes when it raises or a hash is frozen.
        # Where two keys convert to the same key, the later one wins, as with `transform_keys`.
        #
        # ```
        # hash = { a: [{ b: 1 }] }
        # DeepWalk.transform_keys!(hash, &:to_s)
        # hash # => {"a" => [{"b" => 1}]}
        # ```
        def self.transform_keys!(object)
          renamed = list_hashes(object).each_with_object({}.compare_by_identity) do |hash, keys_by_hash|
            keys_by_hash[hash] = hash.keys.map { yield(it) }
          end
          verify_unfrozen(renamed.keys)
          renamed.each { |hash, keys| rename_keys(hash, keys:) }
          object
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # DeepWalk.transform_values({ a: [1, { b: 2 }] }) { it * 10 } # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values(object, &)
          case object
          when ::Hash then object.dup.transform_values! { transform_values(it, &) }
          when ::Array then object.map { transform_values(it, &) }
          else yield(object)
          end
        end

        # Converts every leaf value inside the object with the block, in place, and returns the object. The
        # block runs for every value before anything changes, so nothing changes when it raises or a hash or
        # array is frozen.
        #
        # ```
        # hash = { a: [1, { b: 2 }] }
        # DeepWalk.transform_values!(hash) { it * 10 }
        # hash # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values!(object, &)
          converted = transform_values(object, &)
          verify_unfrozen(list_containers(object))
          copy_leaves(object, from: converted)
          object
        end

        # Yields the key, value, path and parent of every entry below the object, parents first. A value the
        # block puts in `parent[key]` is the one walked next, and an entry the block removes from a hash is skipped.
        # Arrays are walked by position.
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
            next unless holds?(object, it)

            yield it, object[it], path + [it], object
            walk(object[it], path: path + [it], &block) if holds?(object, it)
          end
        end

        def self.list_keys(object)
          case object
          when ::Hash then object.keys
          when ::Array then object.each_index.to_a
          else []
          end
        end

        def self.holds?(container, key)
          container.is_a?(::Hash) ? container.key?(key) : key < container.size
        end

        def self.list_containers(object)
          return [] unless container?(object)

          [object] + list_keys(object).flat_map { list_containers(object[it]) }
        end

        def self.list_hashes(object)
          list_containers(object).grep(::Hash)
        end

        def self.verify_unfrozen(containers)
          frozen = containers.find(&:frozen?)
          raise FrozenError.new("can't modify frozen #{frozen.class}: #{frozen.inspect}", receiver: frozen) if frozen
        end

        def self.rename_keys(hash, keys:)
          values = hash.values
          hash.clear
          keys.zip(values).each { |key, value| hash[key] = value }
        end

        def self.copy_leaves(object, from:, copied: Set.new.compare_by_identity)
          return unless copied.add?(object)

          list_keys(object).each do
            if container?(object[it])
              copy_leaves(object[it], from: from[it], copied:)
            else
              object[it] = from[it]
            end
          end
        end

        def self.container?(object)
          case object
          when ::Hash, ::Array then true
          else false
          end
        end

        def self.build_empty(hash)
          hash.class.allocate.tap do |copy|
            hash.instance_variables.each { copy.instance_variable_set(it, hash.instance_variable_get(it)) }
            copy.default = hash.default
            copy.default_proc = hash.default_proc if hash.default_proc
          end
        end
        private_class_method :walk, :list_keys, :holds?, :list_containers, :list_hashes, :verify_unfrozen,
                             :rename_keys, :copy_leaves, :container?, :build_empty
      end
    end
  end
end
