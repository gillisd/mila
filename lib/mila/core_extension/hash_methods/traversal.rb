module Mila
  module CoreExtension
    module HashMethods
      # Traversal is one walk of a block over every entry below an object, parents first. It yields the key,
      # value, path and parent of each, walks a value the block puts in `parent[key]`, skips an entry the block
      # removes from a hash, and raises CycleError when it meets a hash or array inside itself.
      #
      # ```
      # paths = []
      # Traversal.new { |_, _, path, _| paths << path }.visit({ a: [1] }, path: [])
      # paths # => [[:a], [:a, 0]]
      # ```
      #
      class Traversal
        LEAF = Object.new.freeze
        private_constant :LEAF

        def initialize(&block)
          @block = block
          @lineage = Lineage.new
        end

        # Yields every entry below the object, giving each a path that starts with `path`.
        #
        # ```
        # Traversal.new { |key, _, path, _| p [key, path] }.visit({ a: 1 }, path: [:top])
        # # [:a, [:top, :a]]
        # ```
        def visit(object, path:)
          @lineage.enter(object, key: path.last)
          entries = EntryMap.new(object)
          entries.keys.each_index do
            child = yield_entry(entries, position: it, path:)
            visit(child, path: path + [entries.keys[it]]) unless child.equal?(LEAF)
          end
          @lineage.leave(object)
        end

        private

        def yield_entry(entries, position:, path:)
          entry = entries.find_entry(position)
          return LEAF unless entry

          @block.call(entry.first, entry.last, path + [entry.first], entries.branch)
          descend_into(entries.find_entry(position))
        end

        def descend_into(entry)
          case entry&.last
          when ::Hash, ::Array then entry.last
          else LEAF
          end
        end
      end
    end
  end
end
