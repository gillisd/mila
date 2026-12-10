module Mila
  module CoreExtension
    module HashMethods
      # DeepMerge merges hashes recursively for `deep_merge`, as `ActiveSupport::DeepMergeable` does.
      #
      # ```
      # DeepMerge.merge({ a: { b: 1 } }, with: { a: { c: 2 } }) # => {a: {b: 1, c: 2}}
      # ```
      #
      module DeepMerge
        # Returns a copy of the hash with `with` merged in recursively. Where both hold a hash under the same key
        # the two are merged into a new hash; any other conflict goes to the block, or to the value of `with`
        # when no block is given. Raises CycleError where the merge would meet the same two hashes again, and so
        # never end.
        #
        # ```
        # DeepMerge.merge({ a: 1, b: { c: 1 } }, with: { a: 2, b: { c: 2 } }) # => {a: 2, b: {c: 2}}
        # DeepMerge.merge({ a: 1 }, with: { a: 2 }) { |_, x, y| x + y }     # => {a: 3}
        # ```
        def self.merge(hash, with:, &)
          Merge.new(hash, with:, &).merge_into(hash.dup)
        end

        # Does `merge` in place and returns the hash.
        #
        # ```
        # hash = { a: { b: 1 } }
        # DeepMerge.merge!(hash, with: { a: { c: 2 } })
        # hash # => {a: {b: 1, c: 2}}
        # ```
        def self.merge!(hash, with:, &)
          Merge.new(hash, with:, &).merge_into(hash)
        end
      end
    end
  end
end
