module Mila
  module CoreExtension
    module HashMethods
      # Merge is one recursive merge for `deep_merge`, as `ActiveSupport::DeepMergeable` does it. Where both
      # sides hold a hash under the same key the two are merged into a new hash; any other conflict goes to the
      # block, or to the value of `with` when there is no block. Raises CycleError where the merge would meet the
      # same two hashes again, and so never end.
      #
      # ```
      # hash = { a: { b: 1 } }
      # Merge.new(hash, with: { a: { c: 2 } }).merge_into(hash.dup) # => {a: {b: 1, c: 2}}
      # hash                                                        # => {a: {b: 1}}
      # ```
      #
      class Merge
        def initialize(source, with:, &block)
          @with = with
          @block = block
          @trail = { [source.__id__, with.__id__] => source }
        end

        # Merges `with` into `target`, the source hash itself or a copy of it, and returns `target`.
        #
        # ```
        # hash = { a: 1 }
        # Merge.new(hash, with: { a: 2 }) { |_, x, y| x + y }.merge_into(hash) # => {a: 3}
        # ```
        def merge_into(target)
          merge_level(target, with: @with)
        end

        private

        def merge_level(target, with:)
          target.merge!(with) do |key, own_value, other_value|
            next(@block ? @block.call(key, own_value, other_value) : other_value) unless
              own_value.is_a?(::Hash) && other_value.is_a?(::Hash)

            pair = [own_value.__id__, other_value.__id__]
            raise CycleError, describe_cycle(own_value) if @trail.key?(pair)

            @trail[pair] = own_value
            merge_level(own_value.dup, with: other_value).tap { @trail.delete(pair) }
          end
        end

        def describe_cycle(source)
          "#{trace(source).inspect} refers back to a hash or array that contains it"
        end

        def trace(source)
          (@trail.values << source).each_cons(2).map { |parent, child| Branch.find_key(parent, value: child) }
        end
      end
    end
  end
end
