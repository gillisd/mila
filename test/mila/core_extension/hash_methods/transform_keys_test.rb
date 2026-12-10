require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformKeysTest < ::Minitest::Test
        include Support::HashFixtures
        include Support::Rescue

        using Refinements::Hash

        def test_deep_transform_keys_from_symbols
          assert_equal(@nested_upcase_strings, @nested_symbols.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_from_strings
          assert_equal(@nested_upcase_strings, @nested_strings.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_from_mixed
          assert_equal(@nested_upcase_strings, @nested_mixed.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_in_arrays_of_string_hashes
          assert_equal(@upcase_array_of_hashes, @string_array_of_hashes.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_in_arrays_of_symbol_hashes
          assert_equal(@upcase_array_of_hashes, @symbol_array_of_hashes.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_in_arrays_of_mixed_hashes
          assert_equal(@upcase_array_of_hashes, @mixed_array_of_hashes.deep_transform_keys { it.to_s.upcase })
        end

        def test_deep_transform_keys_does_not_mutate
          copy = @nested_mixed.deep_dup
          copy.deep_transform_keys { it.to_s.upcase }

          assert_equal @nested_mixed, copy
        end

        def test_deep_transform_keys_bang_from_symbols
          assert_equal(@nested_upcase_strings, @nested_symbols.deep_dup.deep_transform_keys! { it.to_s.upcase })
        end

        def test_deep_transform_keys_bang_from_strings
          assert_equal(@nested_upcase_strings, @nested_strings.deep_dup.deep_transform_keys! { it.to_s.upcase })
        end

        def test_deep_transform_keys_bang_from_mixed
          assert_equal(@nested_upcase_strings, @nested_mixed.deep_dup.deep_transform_keys! { it.to_s.upcase })
        end

        def test_deep_transform_keys_bang_in_arrays_of_string_hashes
          assert_equal(@upcase_array_of_hashes, @string_array_of_hashes.deep_dup.deep_transform_keys! {
            it.to_s.upcase
          })
        end

        def test_deep_transform_keys_bang_in_arrays_of_symbol_hashes
          assert_equal(@upcase_array_of_hashes, @symbol_array_of_hashes.deep_dup.deep_transform_keys! {
            it.to_s.upcase
          })
        end

        def test_deep_transform_keys_bang_in_arrays_of_mixed_hashes
          assert_equal(@upcase_array_of_hashes, @mixed_array_of_hashes.deep_dup.deep_transform_keys! { it.to_s.upcase })
        end

        def test_deep_transform_keys_bang_mutates_the_receiver
          copy = @nested_mixed.deep_dup
          copy.deep_transform_keys! { it.to_s.upcase }

          assert_equal @nested_upcase_strings, copy
        end

        def test_deep_transform_keys_bang_leaves_the_original_of_a_copy_alone
          @nested_mixed.deep_dup.deep_transform_keys! { it.to_s.upcase }

          assert_equal({ "a" => { b: { "c" => 3 } } }, @nested_mixed)
        end

        def test_deep_transform_keys_keeps_the_later_of_colliding_keys
          assert_equal({ b: 1, c: 2 }, { a: 1, b: 2 }.deep_transform_keys { it == :a ? :b : :c })
        end

        def test_deep_transform_keys_bang_keeps_the_later_of_colliding_keys
          assert_equal({ b: 1, c: 2 }, { a: 1, b: 2 }.deep_transform_keys! { it == :a ? :b : :c })
        end

        def test_deep_transform_keys_keeps_the_subclass
          assert_instance_of SubclassedHash, SubclassedHash[a: 1].deep_transform_keys(&:to_s)
        end

        def test_deep_transform_keys_keeps_the_default
          assert_equal 5, Hash.new(5).merge!(a: 1).deep_transform_keys(&:to_s)[:missing]
        end

        def test_deep_transform_keys_bang_keeps_nested_hashes
          hash = { a: { b: 1 } }
          inner = hash[:a]
          hash.deep_transform_keys!(&:to_s)

          assert_same inner, hash["a"]
        end

        def test_deep_transform_keys_does_not_mutate_arrays
          copy = @mixed_array_of_hashes.deep_dup
          copy.deep_transform_keys { it.to_s.upcase }

          assert_equal @mixed_array_of_hashes, copy
        end

        def test_deep_transform_keys_needs_a_block
          assert_kind_of(ArgumentError, error_from { @symbols.deep_transform_keys })
        end

        def test_deep_transform_keys_bang_needs_a_block
          assert_kind_of(ArgumentError, error_from { @symbols.deep_transform_keys! })
        end

        def test_deep_transform_keys_bang_without_a_block_leaves_the_hash_alone
          error_from { @symbols.deep_transform_keys! }

          assert_equal({ a: 1, b: 2 }, @symbols)
        end

        def test_deep_transform_keys_compares_keys_by_equality
          hash = { a: 1 }.compare_by_identity

          assert_equal 1, hash.deep_stringify_keys["a"]
        end

        def test_deep_transform_keys_merges_keys_that_convert_alike_in_an_identity_hash
          hash = { a: 1, b: 2 }.compare_by_identity

          assert_equal({ "x" => 2 }, hash.deep_transform_keys { "x" })
        end

        def test_deep_transform_keys_bang_changes_nothing_when_the_block_raises
          hash = { a: { b: 1 }, c: { d: 2 } }
          error_from { hash.deep_transform_keys! { it == :d ? raise(KeyError) : it.to_s } }

          assert_equal({ a: { b: 1 }, c: { d: 2 } }, hash)
        end

        def test_deep_transform_keys_bang_changes_no_nested_hash_of_a_frozen_hash
          inner = { b: 1 }
          error_from { { a: inner }.freeze.deep_transform_keys!(&:to_s) }

          assert_equal({ b: 1 }, inner)
        end

        def test_deep_transform_keys_bang_raises_frozen_error_for_a_frozen_nested_hash
          assert_kind_of(FrozenError, error_from { { a: { b: 1 }.freeze }.deep_transform_keys!(&:to_s) })
        end

        def test_deep_transform_keys_bang_converts_equal_nested_hashes_separately
          assert_equal({ "a" => { "b" => 1 }, "c" => { "b" => 1 } },
                       { a: { b: 1 }, c: { b: 1 } }.deep_transform_keys!(&:to_s))
        end

        def test_deep_transform_keys_bang_passes_basic_objects_through
          value = BasicObject.new

          assert_same value, { a: value }.deep_transform_keys!(&:to_s)["a"]
        end

        def test_deep_transform_keys_keeps_the_instance_variables_of_a_subclass
          hash = TaggedHash.new(:tag).merge!(a: 1)

          assert_equal :tag, hash.deep_transform_keys(&:to_s).tag
        end

        def test_deep_transform_keys_bang_refuses_a_block_that_deletes_an_entry
          hash = { a: 1, b: 2, c: 3 }

          assert_raises(ArgumentError) do
            hash.deep_transform_keys! do
              hash.delete(:c) if it == :a
              it.to_s
            end
          end
        end

        def test_deep_transform_keys_bang_refuses_a_block_that_adds_an_entry
          hash = { a: 1 }

          assert_raises(ArgumentError) do
            hash.deep_transform_keys! do
              hash[:z] = 9
              it.to_s
            end
          end
        end
      end
    end
  end
end
