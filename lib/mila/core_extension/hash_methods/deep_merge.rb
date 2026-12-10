module Mila
  module CoreExtension
    module HashMethods
      # DeepMerge merges hashes recursively for `deep_merge`, as `ActiveSupport::DeepMergeable` does.
      #
      # ```
      # DeepMerge.merge!({ a: { b: 1 } }, with: { a: { c: 2 } }) # => {a: {b: 1, c: 2}}
      # ```
      #
      module DeepMerge
        # Merges `with` into the hash in place and returns the hash. Where both hold a hash under the same key
        # the two are merged recursively into a new hash; any other conflict goes to the block, or to the value
        # of `with` when no block is given.
        #
        # ```
        # DeepMerge.merge!({ a: 1, b: { c: 1 } }, with: { a: 2, b: { c: 2 } }) # => {a: 2, b: {c: 2}}
        # DeepMerge.merge!({ a: 1 }, with: { a: 2 }) { |_, x, y| x + y }     # => {a: 3}
        # ```
        def self.merge!(hash, with:, &)
          Branch.verify_acyclic(hash)
          Branch.verify_acyclic(with)
          merge_into(hash, with:, &)
        end

        def self.merge_into(hash, with:, &block)
          hash.merge!(with) do |key, own_value, other_value|
            if own_value.is_a?(::Hash) && other_value.is_a?(::Hash)
              merge_into(own_value.dup, with: other_value, &block)
            elsif block
              yield(key, own_value, other_value)
            else
              other_value
            end
          end
        end
        private_class_method :merge_into
      end
    end
  end
end
