require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformValuesBlockChangeTest < ::Minitest::Test
        parallelize_me!

        using Refinements::Hash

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

        def test_deep_transform_values_bang_refuses_a_block_that_replaces_a_value
          hash = { a: 1, b: 2 }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash[:b] = 5 if it == 1
              it
            end
          end
        end

        def test_deep_transform_values_bang_refuses_a_block_that_changes_a_default
          inner = { b: 1 }

          assert_raises(ArgumentError) do
            { a: inner }.deep_transform_values! do
              inner.default = 5
              it
            end
          end
        end

        def test_deep_transform_values_bang_converts_what_was_there_before_the_block_ran
          list = [1, 2]
          hash = { x: 0, a: list }
          hash.deep_transform_values! do
            list[1] = { deep: 3 } if it.zero?
            list[1] = 2 if it == 1
            it
          end

          assert_equal({ x: 0, a: [1, 2] }, hash)
        end
      end
    end
  end
end
