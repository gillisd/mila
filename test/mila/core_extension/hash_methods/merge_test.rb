require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class MergeTest < ::Minitest::Test
        include Support::Rescue

        def test_merge_into_names_the_cycle_for_the_hash_it_is_given
          cyclic = {}
          cyclic[:x] = cyclic

          assert_equal "[:x] refers back to a hash or array that contains it",
                       error_from { Merge.new(cyclic).merge_into(cyclic.dup, with: cyclic) }.message
        end

        def test_merge_into_names_the_same_cycle_when_used_again
          first = {}
          second = { x: first }
          first[:x] = second
          merge = Merge.new(first)
          error_from { merge.merge_into(first.dup, with: first) }

          assert_equal "[:x, :x] refers back to a hash or array that contains it",
                       error_from { merge.merge_into(first.dup, with: first) }.message
        end

        def test_merge_into_merges_again_after_the_block_raised
          source = { a: { k: 1 } }
          other = { a: { k: 2 } }
          calls = 0
          merge = Merge.new(source) { |_, own, theirs| (calls += 1) == 1 ? raise("once") : own + theirs }
          error_from { merge.merge_into(source.dup, with: other) }

          assert_equal({ a: { k: 3 } }, merge.merge_into(source.dup, with: other))
        end

        def test_merge_into_keeps_its_trail_when_the_block_merges_again
          source = {}
          source[:x] = { a: 1, y: { z: source } }
          calls = 0
          merge = Merge.new(source) do |_, _, other|
            merge.merge_into({}, with: {}) if (calls += 1) == 1
            other
          end

          assert_equal "[:x, :y, :z] refers back to a hash or array that contains it",
                       error_from { merge.merge_into(source.dup, with: source) }.message
        end
      end
    end
  end
end
