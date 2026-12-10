module Mila
  module CoreExtension
    module HashMethods
      # DeepTransform converts every hash key or every leaf value inside an object that may be a hash, an
      # array or a leaf, for the `deep_transform_` methods of HashMethods. Every hash it builds keeps the
      # class, default and default proc of the hash it came from.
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
          Branch.verify_acyclic(object)
          rebuild_keys(object, lineage: Lineage.new(object), &)
        end

        # Converts every hash key inside the object with the block, in place, and returns the object. The block
        # runs for every key before any hash changes, so nothing changes when it raises or a hash is frozen.
        # Where two keys convert to the same key, the later one wins, as with `transform_keys`. The block must not
        # add or remove entries: if it does, this raises ArgumentError and changes nothing itself.
        #
        # ```
        # hash = { a: [{ b: 1 }] }
        # DeepTransform.transform_keys!(hash, &:to_s)
        # hash # => {"a" => [{"b" => 1}]}
        # ```
        def self.transform_keys!(object)
          Branch.verify_acyclic(object)
          entries = capture_entries(object)
          renamed = entries.keys.grep(::Hash).each_with_object({}.compare_by_identity) do |hash, keys_by_hash|
            keys_by_hash[hash] = hash.keys.map { yield(it) }
          end
          verify_untouched(entries)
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
          Branch.verify_acyclic(object)
          rebuild_values(object, lineage: Lineage.new(object), &)
        end

        # Converts every leaf value inside the object with the block, in place, and returns the object. The
        # block runs for every value before anything changes, so nothing changes when it raises or a hash or
        # array is frozen. The block must not add or remove entries: if it does, this raises ArgumentError and
        # changes nothing itself.
        #
        # ```
        # hash = { a: [1, { b: 2 }] }
        # DeepTransform.transform_values!(hash) { it * 10 }
        # hash # => {a: [10, {b: 20}]}
        # ```
        def self.transform_values!(object, &)
          Branch.verify_acyclic(object)
          entries = capture_entries(object)
          converted = rebuild_watching(object, entries:, &)
          verify_untouched(entries)
          verify_unfrozen(entries.keys)
          copy_leaves(object, from: converted)
          object
        end

        def self.rebuild_keys(object, lineage:, &)
          case object
          when ::Hash
            object.each_with_object(build_empty(object)) do |(key, value), copy|
              copy[yield(key)] = lineage.follow(value, key:) { rebuild_keys(value, lineage:, &) }
            end
          when ::Array then lineage.follow_values(object) { rebuild_keys(it, lineage:, &) }
          else object
          end
        end

        def self.rebuild_values(object, lineage:, &)
          case object
          when Branch then lineage.follow_values(object) { rebuild_values(it, lineage:, &) }
          else yield(object)
          end
        end

        def self.rebuild_watching(object, entries:, &)
          rebuild_values(object, lineage: Lineage.new(object), &)
        rescue CycleError
          verify_untouched(entries)
          raise
        end

        def self.capture_entries(object)
          Branch.list_from(object).each_with_object({}.compare_by_identity) do |branch, entries|
            entries[branch] = list_entries(branch)
          end
        end

        def self.verify_untouched(entries_by_branch)
          untouched = entries_by_branch.all? do |branch, entries|
            current = list_entries(branch)
            current.size == entries.size && current.zip(entries).all? { |now, before| now.equal?(before) }
          end
          raise ArgumentError, "the block changed a hash or array it is transforming" unless untouched
        end

        def self.list_entries(branch)
          Branch.list_keys(branch).flat_map { [it, branch[it]] }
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

          Branch.list_keys(object).each do
            case object[it]
            when Branch then copy_leaves(object[it], from: from[it], copied:)
            else object[it] = from[it]
            end
          end
        end

        def self.build_empty(hash)
          hash.class.allocate.tap do |copy|
            hash.instance_variables.each { copy.instance_variable_set(it, hash.instance_variable_get(it)) }
            copy.default = hash.default
            copy.default_proc = hash.default_proc if hash.default_proc
          end
        end
        private_class_method :rebuild_keys, :rebuild_values, :rebuild_watching, :capture_entries,
                             :verify_untouched, :list_entries, :verify_unfrozen, :rename_keys, :copy_leaves,
                             :build_empty
      end
    end
  end
end
