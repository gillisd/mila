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
      # Merge.new.merge_copy_of(hash, with: { a: { c: 2 } }) # => {a: {b: 1, c: 2}}
      # hash                                                 # => {a: {b: 1}}
      # ```
      #
      class Merge
        def initialize(&block)
          @block = block
        end

        # Merges `with` into `target`, in place, and returns `target`.
        #
        # ```
        # hash = { a: 1 }
        # Merge.new { |_, x, y| x + y }.merge_into(hash, with: { a: 2 }) # => {a: 3}
        # hash                                                           # => {a: 3}
        # ```
        def merge_into(target, with:)
          start(target, with:, source: target)
        end

        # Returns a copy of `source` with `with` merged into it, leaving `source` alone.
        #
        # ```
        # Merge.new.merge_copy_of({ a: { b: 1 } }, with: { a: { c: 2 } }) # => {a: {b: 1, c: 2}}
        # ```
        def merge_copy_of(source, with:)
          start(source.dup, with:, source:)
        end

        private

        def start(target, with:, source:)
          begin
            outer_trail = @trail
            @trail = { [source.__id__, with.__id__] => nil }
            merge_level(target, with:)
          ensure
            @trail = outer_trail
          end
        end

        def merge_level(target, with:)
          target.merge!(with) do |key, own_value, other_value|
            next settle(key, own: own_value, other: other_value) unless
              own_value.is_a?(::Hash) && other_value.is_a?(::Hash)

            enter_pair(own_value, other: other_value, key:)
            merge_level(own_value.dup, with: other_value).tap { leave_pair(own_value, other: other_value) }
          end
        end

        def enter_pair(own, other:, key:)
          pair = [own.__id__, other.__id__]
          reject_cycle(key) if @trail.key?(pair)

          @trail[pair] = key
        end

        def leave_pair(own, other:)
          @trail.delete([own.__id__, other.__id__])
        end

        def settle(key, own:, other:)
          @block ? @block.call(key, own, other) : other
        end

        def reject_cycle(key)
          path = @trail.values.drop(1) << key
          raise CycleError, "#{path.inspect} refers back to a hash or array that contains it"
        end
      end
    end
  end
end
