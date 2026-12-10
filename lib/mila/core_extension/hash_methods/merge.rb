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
      # Merge.new(hash).merge_into(hash.dup, with: { a: { c: 2 } }) # => {a: {b: 1, c: 2}}
      # hash                                                        # => {a: {b: 1}}
      # ```
      #
      class Merge
        # Starts a merge into `source`: `merge_into` is then given `source` itself, or a copy of it.
        def initialize(source, &block)
          @source = source
          @block = block
          @trail = {}
        end

        # Merges `with` into `target` and returns `target`.
        #
        # ```
        # hash = { a: 1 }
        # Merge.new(hash) { |_, x, y| x + y }.merge_into(hash, with: { a: 2 }) # => {a: 3}
        # ```
        def merge_into(target, with:)
          open_trail(with:)
          target.merge!(with) do |key, own_value, other_value|
            next settle(key, own: own_value, other: other_value) unless
              own_value.is_a?(::Hash) && other_value.is_a?(::Hash)

            enter_pair(own_value, other: other_value)
            merge_into(own_value.dup, with: other_value).tap { leave_pair(own_value, other: other_value) }
          end.tap { close_trail }
        end

        private

        def open_trail(with:)
          @trail[[@source.__id__, with.__id__]] = @source if @trail.empty?
        end

        def close_trail
          @trail.clear if @trail.size == 1
        end

        def enter_pair(own, other:)
          pair = [own.__id__, other.__id__]
          raise CycleError, describe_cycle(own) if @trail.key?(pair)

          @trail[pair] = own
        end

        def leave_pair(own, other:)
          @trail.delete([own.__id__, other.__id__])
        end

        def settle(key, own:, other:)
          @block ? @block.call(key, own, other) : other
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
