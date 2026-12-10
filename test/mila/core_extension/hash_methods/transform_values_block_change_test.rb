require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class TransformValuesBlockChangeTest < ::Minitest::Test
        include Support::HashFixtures
        include Support::Rescue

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
      end
    end
  end
end
