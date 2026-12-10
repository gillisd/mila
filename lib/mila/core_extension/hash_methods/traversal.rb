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
          Branch.list_keys(object).each do
            next unless Branch.holds_key?(object, key: it)

            @block.call(it, Branch.fetch_value(object, key: it), path + [it], object)
            visit(Branch.fetch_value(object, key: it), path: path + [it]) if Branch.holds_branch?(object, key: it)
          end
          @lineage.leave(object)
        end
      end
    end
  end
end
