require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformKeysTest < ::Minitest::Test
        parallelize_me!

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

        def test_deep_transform_keys_keeps_the_later_of_colliding_keys
          assert_equal({ b: 1, c: 2 }, { a: 1, b: 2 }.deep_transform_keys { it == :a ? :b : :c })
        end

        def test_deep_transform_keys_keeps_the_subclass
          converted = SubclassedHash[a: 1].deep_transform_keys(&:to_s)

          assert_instance_of SubclassedHash, converted
        end

        def test_deep_transform_keys_keeps_the_default
          assert_equal 5, Hash.new(5).merge!(a: 1).deep_transform_keys(&:to_s)[:missing]
        end

        def test_deep_transform_keys_does_not_mutate_arrays
          copy = @mixed_array_of_hashes.deep_dup
          copy.deep_transform_keys { it.to_s.upcase }

          assert_equal @mixed_array_of_hashes, copy
        end

        def test_deep_transform_keys_needs_a_block
          assert_kind_of(ArgumentError, error_from { @symbols.deep_transform_keys })
        end

        def test_deep_transform_keys_compares_keys_by_equality
          hash = { a: 1 }.compare_by_identity

          assert_equal 1, hash.deep_stringify_keys["a"]
        end

        def test_deep_transform_keys_merges_keys_that_convert_alike_in_an_identity_hash
          hash = { a: 1, b: 2 }.compare_by_identity

          assert_equal({ "x" => 2 }, hash.deep_transform_keys { "x" })
        end

        def test_deep_transform_keys_keeps_the_instance_variables_of_a_subclass
          hash = TaggedHash.new(:tag).merge!(a: 1)
          converted = hash.deep_transform_keys(&:to_s)

          assert_equal :tag, converted.tag
        end

        def test_deep_transform_keys_keeps_the_default_proc
          hash = Hash.new { |_, key| key * 2 }.merge!(a: 1)

          assert_equal "zz", hash.deep_transform_keys(&:to_s)["z"]
        end

        def test_deep_transform_keys_keeps_a_nested_subclass
          assert_instance_of SubclassedHash, { a: SubclassedHash[b: 1] }.deep_transform_keys(&:to_s)["a"]
        end

        def test_deep_transform_keys_keeps_the_default_a_hash_had_before_the_block_ran
          inner = Hash.new(0).merge!(x: 1)
          converted = { a: 0, b: inner }.deep_transform_keys do
            inner.default = 99 if it == :a
            inner.default = 0 if it == :x
            it
          end
          converted_inner = converted[:b]

          assert_equal 0, converted_inner.default
        end
      end
    end
  end
end
