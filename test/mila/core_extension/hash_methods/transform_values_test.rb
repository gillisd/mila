require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformValuesTest < ::Minitest::Test
        parallelize_me!

        include Support::HashFixtures
        include Support::Rescue

        using Refinements::Hash

        def test_deep_transform_values_flat
          converted = @strings.deep_transform_values(&:to_s)

          assert_equal({ "a" => "1", "b" => "2" }, converted)
        end

        def test_deep_transform_values_nested
          converted = @nested_strings.deep_transform_values(&:to_s)

          assert_equal({ "a" => { "b" => { "c" => "3" } } }, converted)
        end

        def test_deep_transform_values_in_arrays
          converted = @string_array_of_hashes.deep_transform_values(&:to_s)

          assert_equal({ "a" => [{ "b" => "2" }, { "c" => "3" }, "4"] }, converted)
        end

        def test_deep_transform_values_does_not_mutate
          copy = @nested_mixed.deep_dup
          copy.deep_transform_values(&:to_s)

          assert_equal @nested_mixed, copy
        end

        def test_deep_transform_values_keeps_the_subclass
          converted = SubclassedHash[a: 1].deep_transform_values(&:to_s)

          assert_instance_of SubclassedHash, converted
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

        def test_deep_transform_values_keeps_the_instance_variables_of_a_subclass
          converted = TaggedHash.new(:tag).merge!(a: 1).deep_transform_values(&:to_s)

          assert_equal :tag, converted.tag
        end
      end
    end
  end
end
