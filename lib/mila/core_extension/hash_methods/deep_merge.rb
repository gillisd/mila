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
        # when no block is given. Raises CycleError where following a shared key leads back to a hash it came
        # through.
        #
        # ```
        # DeepMerge.merge({ a: 1, b: { c: 1 } }, with: { a: 2, b: { c: 2 } }) # => {a: 2, b: {c: 2}}
        # DeepMerge.merge({ a: 1 }, with: { a: 2 }) { |_, x, y| x + y }     # => {a: 3}
        # ```
        def self.merge(hash, with:, &)
          merge_into(hash.dup, with:, lineages: [Lineage.new(hash), Lineage.new(with)], &)
        end

        # Does `merge` in place and returns the hash.
        #
        # ```
        # hash = { a: { b: 1 } }
        # DeepMerge.merge!(hash, with: { a: { c: 2 } })
        # hash # => {a: {b: 1, c: 2}}
        # ```
        def self.merge!(hash, with:, &)
          merge_into(hash, with:, lineages: [Lineage.new(hash), Lineage.new(with)], &)
        end

        def self.merge_into(hash, with:, lineages:, &block)
          hash.merge!(with) do |key, own_value, other_value|
            if own_value.is_a?(::Hash) && other_value.is_a?(::Hash)
              merge_below(own_value, with: other_value, key:, lineages:, &block)
            elsif block
              yield(key, own_value, other_value)
            else
              other_value
            end
          end
        end

        def self.merge_below(own_value, with:, key:, lineages:, &)
          own_lineage, other_lineage = lineages
          own_lineage.follow(own_value, key:) do
            other_lineage.follow(with, key:) { merge_into(own_value.dup, with:, lineages:, &) }
          end
        end
        private_class_method :merge_into, :merge_below
      end
    end
  end
end
