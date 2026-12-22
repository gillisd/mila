require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class MergeTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        def test_merge_copy_of_names_the_cycle_of_its_source
          cyclic = {}
          cyclic[:x] = cyclic

          assert_equal "[:x] refers back to a hash or array that contains it",
                       error_from { Merge.new.merge_copy_of(cyclic, with: cyclic) }.message
        end

        def test_merge_copy_of_names_the_same_cycle_when_used_again
          first = {}
          second = { x: first }
          first[:x] = second
          merge = Merge.new
          error_from { merge.merge_copy_of(first, with: first) }

          assert_equal "[:x, :x] refers back to a hash or array that contains it",
                       error_from { merge.merge_copy_of(first, with: first) }.message
        end

        def test_merge_copy_of_merges_again_after_the_block_raised
          source = { a: { k: 1 } }
          other = { a: { k: 2 } }
          calls = 0
          merge = Merge.new { |_, own, theirs| (calls += 1) == 1 ? raise("once") : own + theirs }
          error_from { merge.merge_copy_of(source, with: other) }
          merged = merge.merge_copy_of(source, with: other)

          assert_equal({ a: { k: 3 } }, merged)
        end

        def test_merge_copy_of_keeps_its_trail_when_the_block_merges_again
          source = {}
          source[:x] = { a: 1, y: { z: source } }
          calls = 0
          merge = Merge.new do |_, _, other|
            merge.merge_into({}, with: {}) if (calls += 1) == 1
            other
          end

          assert_equal "[:x, :y, :z] refers back to a hash or array that contains it",
                       error_from { merge.merge_copy_of(source, with: source) }.message
        end

        def test_merge_copy_of_leaves_the_source_alone
          source = { a: { b: 1 } }
          Merge.new.merge_copy_of(source, with: { a: { c: 2 } })

          assert_equal({ a: { b: 1 } }, source)
        end

        def test_merge_into_merges_in_place
          target = { a: { b: 1 } }
          Merge.new.merge_into(target, with: { a: { c: 2 } })

          assert_equal({ a: { b: 1, c: 2 } }, target)
        end

        def test_merge_into_names_the_cycle_of_its_target
          cyclic = {}
          cyclic[:x] = cyclic

          assert_equal "[:x] refers back to a hash or array that contains it",
                       error_from { Merge.new.merge_into(cyclic, with: cyclic) }.message
        end

        def test_merge_copy_of_names_the_keys_it_followed_when_a_hash_is_also_a_key
          inner = {}
          outer = {}.compare_by_identity
          outer[inner] = 1
          outer[:x] = inner
          inner[:y] = outer

          assert_equal "[:x, :y] refers back to a hash or array that contains it",
                       error_from { Merge.new.merge_copy_of(outer, with: outer) }.message
        end
      end
    end
  end
end
