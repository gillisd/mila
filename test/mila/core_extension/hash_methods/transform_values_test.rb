require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformValuesTest < ::Minitest::Test
        include Support::HashFixtures
        include Support::Rescue

        using Refinements::Hash

        def test_deep_transform_values_flat
          assert_equal({ "a" => "1", "b" => "2" }, @strings.deep_transform_values(&:to_s))
        end

        def test_deep_transform_values_nested
          assert_equal({ "a" => { "b" => { "c" => "3" } } }, @nested_strings.deep_transform_values(&:to_s))
        end

        def test_deep_transform_values_in_arrays
          assert_equal(
            { "a" => [{ "b" => "2" }, { "c" => "3" }, "4"] },
            @string_array_of_hashes.deep_transform_values(&:to_s),
          )
        end

        def test_deep_transform_values_does_not_mutate
          copy = @nested_mixed.deep_dup
          copy.deep_transform_values(&:to_s)

          assert_equal @nested_mixed, copy
        end

        def test_deep_transform_values_bang_flat
          assert_equal({ "a" => "1", "b" => "2" }, @strings.deep_transform_values!(&:to_s))
        end

        def test_deep_transform_values_bang_nested
          assert_equal({ "a" => { "b" => { "c" => "3" } } }, @nested_strings.deep_transform_values!(&:to_s))
        end

        def test_deep_transform_values_bang_in_arrays
          assert_equal(
            { "a" => [{ "b" => "2" }, { "c" => "3" }, "4"] },
            @string_array_of_hashes.deep_transform_values!(&:to_s),
          )
        end

        def test_deep_transform_values_bang_mutates_the_receiver
          copy = @nested_mixed.deep_dup
          copy.deep_transform_values!(&:to_s)

          assert_equal({ "a" => { b: { "c" => "3" } } }, copy)
        end

        def test_deep_transform_values_bang_leaves_the_original_of_a_copy_alone
          @nested_mixed.deep_dup.deep_transform_values!(&:to_s)

          assert_equal({ "a" => { b: { "c" => 3 } } }, @nested_mixed)
        end

        def test_deep_transform_values_keeps_the_subclass
          assert_instance_of SubclassedHash, SubclassedHash[a: 1].deep_transform_values(&:to_s)
        end

        def test_deep_transform_values_keeps_nested_subclasses
          assert_instance_of SubclassedHash, { a: SubclassedHash[b: 1] }.deep_transform_values(&:to_s)[:a]
        end

        def test_deep_transform_values_leaves_empty_containers
          assert_equal({ a: {}, b: [] }, { a: {}, b: [] }.deep_transform_values { :x })
        end

        def test_deep_transform_values_does_not_mutate_arrays
          copy = @string_array_of_hashes.deep_dup
          copy.deep_transform_values(&:to_s)

          assert_equal @string_array_of_hashes, copy
        end

        def test_deep_transform_values_needs_a_block
          assert_kind_of(ArgumentError, error_from { @symbols.deep_transform_values })
        end

        def test_deep_transform_values_bang_needs_a_block
          assert_kind_of(ArgumentError, error_from { @symbols.deep_transform_values! })
        end

        def test_deep_transform_values_bang_changes_nothing_when_the_block_raises
          hash = { a: 1, b: { c: 2 } }
          error_from { hash.deep_transform_values! { it == 2 ? raise(KeyError) : it * 10 } }

          assert_equal({ a: 1, b: { c: 2 } }, hash)
        end

        def test_deep_transform_values_bang_changes_nothing_when_a_nested_hash_is_frozen
          hash = { a: 1, b: { c: 1 }.freeze }
          error_from { hash.deep_transform_values!(&:succ) }

          assert_equal 1, hash[:a]
        end

        def test_deep_transform_values_bang_keeps_nested_hashes
          hash = { a: { b: 1 } }
          inner = hash[:a]
          hash.deep_transform_values!(&:succ)

          assert_same inner, hash[:a]
        end

        def test_deep_transform_values_bang_converts_a_shared_hash_once
          shared = { x: 1 }
          { a: shared, b: shared }.deep_transform_values! { [it] }

          assert_equal({ x: [1] }, shared)
        end

        def test_deep_transform_values_bang_leaves_containers_the_block_returns_alone
          returned = [7]
          shared = { x: 1 }
          { a: shared, b: shared }.deep_transform_values! { returned }

          assert_equal [7], returned
        end

        def test_deep_transform_values_bang_passes_basic_objects_to_the_block
          assert_equal({ a: 0 }, { a: BasicObject.new }.deep_transform_values! { 0 })
        end

        def test_deep_transform_values_bang_refuses_a_block_that_adds_an_entry
          hash = { a: 1, b: 2 }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash[:z] = 9
              it
            end
          end
        end

        def test_deep_transform_values_bang_refuses_a_block_that_deletes_an_entry
          hash = { a: 1, b: 2 }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash.delete(:b)
              it + 1
            end
          end
        end

        def test_deep_transform_values_bang_refuses_a_block_that_shrinks_an_array
          hash = { a: [1, 2] }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash[:a].pop
              it
            end
          end
        end

        def test_deep_transform_values_bang_keeps_only_the_blocks_own_change
          hash = { a: 1, b: 2 }
          error_from do
            hash.deep_transform_values! do
              hash[:z] ||= 9
              it + 1
            end
          end

          assert_equal({ a: 1, b: 2, z: 9 }, hash)
        end

        def test_deep_transform_values_bang_says_the_block_changed_the_hash
          hash = { a: 1 }
          error = error_from do
            hash.deep_transform_values! do
              hash[:z] = 9
              it
            end
          end

          assert_equal "the block changed a hash or array it is transforming", error.message
        end

        def test_deep_transform_values_bang_raises_for_a_frozen_nested_array
          assert_raises(FrozenError) { { a: 1, b: [2].freeze }.deep_transform_values!(&:succ) }
        end

        def test_deep_transform_values_bang_leaves_the_hash_alone_when_a_nested_array_is_frozen
          hash = { a: 1, b: [2].freeze }
          error_from { hash.deep_transform_values!(&:succ) }

          assert_equal 1, hash[:a]
        end

        def test_deep_transform_values_bang_raises_for_a_frozen_hash
          assert_raises(FrozenError) { { a: 1 }.freeze.deep_transform_values!(&:succ) }
        end

        def test_deep_transform_values_keeps_the_instance_variables_of_a_subclass
          assert_equal :tag, TaggedHash.new(:tag).merge!(a: 1).deep_transform_values(&:to_s).tag
        end

        def test_deep_transform_values_bang_refuses_a_block_that_replaces_a_value
          hash = { a: 1, b: 2 }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash[:b] = 5 if it == 1
              it
            end
          end
        end
      end
    end
  end
end
