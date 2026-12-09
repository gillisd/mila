require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DeepMergeTest < ::Minitest::Test
        using Refinements::Hash

        def setup
          @hash1 = { a: "a", b: "b", c: { c1: "c1", c2: "c2", c3: { d1: "d1" } } }
          @hash2 = { a: 1, c: { c1: 2, c3: { d2: "d2" } } }
          @merged = { a: 1, b: "b", c: { c1: 2, c2: "c2", c3: { d1: "d1", d2: "d2" } } }
          @merged_with_block = {
            a: [:a, "a", 1],
            b: "b",
            c: { c1: [:c1, "c1", 2], c2: "c2", c3: { d1: "d1", d2: "d2" } },
          }
        end

        def test_deep_merge
          assert_equal @merged, @hash1.deep_merge(@hash2)
        end

        def test_deep_merge_bang
          @hash1.deep_merge!(@hash2)

          assert_equal @merged, @hash1
        end

        def test_deep_merge_bang_returns_the_receiver
          assert_same @hash1, @hash1.deep_merge!(@hash2)
        end

        def test_deep_merge_with_block
          assert_equal @merged_with_block, @hash1.deep_merge(@hash2) { |key, old, new| [key, old, new] }
        end

        def test_deep_merge_bang_with_block
          @hash1.deep_merge!(@hash2) { |key, old, new| [key, old, new] }

          assert_equal @merged_with_block, @hash1
        end

        def test_deep_merge_with_falsey_values
          assert_equal({ e: [:e, false, "e"] }, { e: false }.deep_merge({ e: "e" }) { |key, old, new| [key, old, new] })
        end

        def test_deep_merge_bang_with_falsey_values
          hash = { e: false }
          hash.deep_merge!({ e: "e" }) { |key, old, new| [key, old, new] }

          assert_equal({ e: [:e, false, "e"] }, hash)
        end

        def test_deep_merge_does_not_mutate_the_receiver
          hash = { c: { c1: "c1" } }
          hash.deep_merge(c: { c2: "c2" })

          assert_equal({ c: { c1: "c1" } }, hash)
        end

        def test_deep_merge_does_not_mutate_the_argument
          other = { c: { c2: "c2" } }
          { c: { c1: "c1" } }.deep_merge(other)

          assert_equal({ c: { c2: "c2" } }, other)
        end
      end
    end
  end
end
