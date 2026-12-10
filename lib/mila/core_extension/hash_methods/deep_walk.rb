module Mila
  module CoreExtension
    module HashMethods
      # DeepWalk visits every entry of an object that may be a hash, an array or a leaf, and every entry of
      # the hashes and arrays inside it, for `deep_traverse`.
      #
      # ```
      # DeepWalk.enumerate({ a: [1] }).map { |key, _, _, _| key } # => [:a, 0]
      # ```
      #
      module DeepWalk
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
          Branch.verify_acyclic(object)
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
          Branch.list_keys(object).each do
            next unless Branch.holds_key?(object, key: it)

            yield it, object[it], path + [it], object
            walk(object[it], path: path + [it], &block) if Branch.holds_key?(object, key: it)
          end
        end
        private_class_method :walk
      end
    end
  end
end
