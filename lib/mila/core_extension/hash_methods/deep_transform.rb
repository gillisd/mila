module Mila
  module CoreExtension
    module HashMethods
      # DeepTransform converts every hash key or every leaf value inside an object that may be a hash, an
      # array or a leaf, for the `deep_transform_` methods of HashMethods, as a copy or in place.
      #
      # ```
      # DeepTransform.transform_keys({ a: [{ b: 1 }] }, &:to_s)    # => {"a" => [{"b" => 1}]}
      # DeepTransform.transform_values({ a: [1, 2] }) { it * 10 } # => {a: [10, 20]}
      # ```
      #
      module DeepTransform
        # Returns a copy of the object with every hash key converted by the block. Like `Hash#transform_keys`,
        # the copies compare keys by equality even where the original compares them by identity.
        #
        # ```
        # DeepTransform.transform_keys({ a: { b: 1 } }, &:to_s) # => {"a" => {"b" => 1}}
        # ```
        def self.transform_keys(object, &)
          Conversion.new(&).convert_keys(object)
        end

        # Converts every hash key inside the object with the block, in place, and returns the object. The block
        # runs for every key before any hash changes, so nothing changes when it raises or a hash is frozen.
        # Where two keys convert to the same key, the later one wins, as with `transform_keys`. The block must leave
        # what it converts as it found it: otherwise, this raises ArgumentError and changes nothing itself.
        #
        # ```
        # hash = { a: [{ b: 1 }] }
        # DeepTransform.transform_keys!(hash, &:to_s)
        # hash # => {"a" => [{"b" => 1}]}
        # ```
        def self.transform_keys!(object)
          recorded = Identity.record(object)
          renamed = recorded.keys.grep(::Hash).each_with_object({}.compare_by_identity) do |hash, keys_by_hash|
            keys_by_hash[hash] = hash.keys.map { yield(it) }
          end
          Identity.verify_unchanged(recorded)
          verify_unfrozen(renamed.keys)
          renamed.each { |hash, keys| rename_keys(hash, keys:) }
          object
        end

        # Returns a copy of the object with every leaf value converted by the block.
        #
        # ```
        # DeepTransform.transform_values({ a: [1, { b: 2 }] }) { it * 10 } # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values(object, &)
          Conversion.new(&).convert_values(object)
        end

        # Converts every leaf value inside the object with the block, in place, and returns the object. The
        # block runs for every value before anything changes, so nothing changes when it raises or a hash or
        # array is frozen. The block must leave what it converts as it found it: otherwise, this raises
        # ArgumentError and changes nothing itself.
        #
        # ```
        # hash = { a: [1, { b: 2 }] }
        # DeepTransform.transform_values!(hash) { it * 10 }
        # hash # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values!(object, &)
          recorded = Identity.record(object)
          converted = rebuild_watching(object, recorded:, &)
          Identity.verify_unchanged(recorded)
          verify_unfrozen(recorded.keys)
          copy_leaves(object, from: converted)
          object
        end

        def self.rebuild_watching(object, recorded:, &)
          Conversion.new(&).convert_values(object)
        rescue CycleError
          Identity.verify_unchanged(recorded)
          raise
        end

        def self.verify_unfrozen(branches)
          frozen = branches.find(&:frozen?)
          raise FrozenError.new("can't modify frozen #{frozen.class}: #{frozen.inspect}", receiver: frozen) if frozen
        end

        def self.rename_keys(hash, keys:)
          values = hash.values
          hash.clear
          keys.zip(values).each { |key, value| hash[key] = value }
        end

        def self.copy_leaves(object, from:, copied: Set.new.compare_by_identity)
          return unless copied.add?(object)

          values = list_values(object)
          converted = list_values(from)
          values.each_index do
            case values[it]
            when ::Hash, ::Array then copy_leaves(values[it], from: converted[it], copied:)
            else values[it] = converted[it]
            end
          end
          restore(object, values:)
        end

        def self.list_values(branch)
          case branch
          when ::Hash then branch.values
          else branch.dup
          end
        end

        def self.restore(branch, values:)
          case branch
          when ::Hash
            index = -1
            branch.transform_values! { values[index += 1] }
          else branch.replace(values)
          end
        end

        private_class_method :rebuild_watching,
                             :verify_unfrozen, :rename_keys,
                             :copy_leaves, :list_values, :restore
      end
    end
  end
end
