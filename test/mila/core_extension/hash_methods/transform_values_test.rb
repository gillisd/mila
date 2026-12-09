require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformValuesTest < ::Minitest::Test
        include Support::HashFixtures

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
      end
    end
  end
end
