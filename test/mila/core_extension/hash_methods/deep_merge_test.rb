require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DeepMergeTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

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
          merged = @hash1.deep_merge(@hash2)

          assert_equal @merged, merged
        end

        def test_deep_merge_bang
          @hash1.deep_merge!(@hash2)

          assert_equal @merged, @hash1
        end

        def test_deep_merge_bang_returns_the_receiver
          returned_hash = @hash1.deep_merge!(@hash2)

          assert_same @hash1, returned_hash
        end

        def test_deep_merge_with_block
          merged = @hash1.deep_merge(@hash2) { |key, old, new| [key, old, new] }

          assert_equal @merged_with_block, merged
        end

        def test_deep_merge_bang_with_block
          @hash1.deep_merge!(@hash2) { |key, old, new| [key, old, new] }

          assert_equal @merged_with_block, @hash1
        end

        def test_deep_merge_with_falsey_values
          merged = { e: false }.deep_merge({ e: "e" }) { |key, old, new| [key, old, new] }

          assert_equal({ e: [:e, false, "e"] }, merged)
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

        def test_deep_merge_bang_leaves_nested_receiver_hashes_alone
          inner = { b: 1 }
          { a: inner }.deep_merge!(a: { c: 2 })

          assert_equal({ b: 1 }, inner)
        end

        def test_deep_merge_bang_with_a_frozen_nested_hash
          merged = { a: { b: 1 }.freeze }.deep_merge!(a: { c: 2 })

          assert_equal({ a: { b: 1, c: 2 } }, merged)
        end

        def test_deep_merge_scalar_replaces_hash
          merged = { a: { b: 1 } }.deep_merge(a: 1)

          assert_equal({ a: 1 }, merged)
        end

        def test_deep_merge_hash_replaces_scalar
          merged = { a: 1 }.deep_merge(a: { b: 1 })

          assert_equal({ a: { b: 1 } }, merged)
        end

        def test_deep_merge_block_settles_hash_against_scalar
          merged = { a: { b: 1 } }.deep_merge(a: 1) { :settled }

          assert_equal({ a: :settled }, merged)
        end

        def test_deep_merge_refuses_nil
          assert_raises(ArgumentError) { {}.deep_merge(nil) }
        end

        def test_deep_merge_bang_refuses_nil
          assert_raises(ArgumentError) { {}.deep_merge!(nil) }
        end

        def test_deep_merge_names_what_it_was_given
          assert_equal "deep_merge needs a hash, not nil", error_from { {}.deep_merge(nil) }.message
        end

        def test_deep_merge_keeps_a_subclass
          merged = Support::HashFixtures::SubclassedHash[a: 1].deep_merge(b: 2)

          assert_instance_of Support::HashFixtures::SubclassedHash, merged
        end

        def test_deep_merge_keeps_the_default_proc
          assert_equal "x", Hash.new { |_, key| key.to_s }.merge!(a: 1).deep_merge(b: 2)[:x]
        end

        def test_deep_merge_keeps_a_nested_subclass_after_a_conflict
          assert_instance_of Support::HashFixtures::SubclassedHash,
                             { a: Support::HashFixtures::SubclassedHash[b: 1] }.deep_merge(a: { c: 2 })[:a]
        end

        def test_deep_merge_refuses_a_basic_object
          assert_raises(ArgumentError) { {}.deep_merge(BasicObject.new) }
        end

        def test_deep_merge_bang_refuses_a_basic_object
          assert_raises(ArgumentError) { {}.deep_merge!(BasicObject.new) }
        end

        def test_deep_merge_names_a_basic_object_by_its_own_inspect
          named = Class.new(BasicObject) do
            def inspect
              "named"
            end
          end

          assert_equal "deep_merge needs a hash, not named", error_from { {}.deep_merge(named.new) }.message
        end
      end
    end
  end
end
