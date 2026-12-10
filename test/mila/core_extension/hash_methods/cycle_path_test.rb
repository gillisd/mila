require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class CyclePathTest < ::Minitest::Test
        include Support::Rescue

        using Refinements::Hash

        def setup
          @cyclic = {}
          @cyclic[:a] = @cyclic
        end

        def test_deep_merge_names_the_path_of_a_cyclic_receiver
          assert_equal "[:a] refers back to a hash or array that contains it",
                       error_from { @cyclic.deep_merge(@cyclic) }.message
        end

        def test_message_names_the_path_back
          assert_equal "[:a] refers back to a hash or array that contains it", error_from { @cyclic.deep_dup }.message
        end

        def test_message_names_a_key_the_cycle_runs_through
          hash = {}
          key = { h: hash }
          hash[key] = 1

          assert_equal "[#{key.inspect}, :h] refers back to a hash or array that contains it",
                       error_from { hash.deep_dup }.message
        end

        def test_message_names_the_keys_followed_when_a_hash_is_also_a_key
          inner = {}
          outer = {}.compare_by_identity
          outer[inner] = 1
          outer[:x] = inner
          inner[:y] = outer

          assert_equal "[:x, :y] refers back to a hash or array that contains it",
                       error_from { outer.deep_transform_values(&:itself) }.message
        end

        def test_deep_traverse_names_the_keys_it_followed_when_the_block_moves_an_ancestor
          tail = {}
          outer = { a: { b: 1 }, d: tail }
          error = error_from do
            outer.deep_traverse do |key, *|
              outer[:a] = 5 if key == :b
              tail[:z] = outer if key == :b
            end
          end

          assert_equal "[:d, :z] refers back to a hash or array that contains it", error.message
        end

        def test_deep_transform_keys_names_the_keys_it_followed_when_the_block_moves_an_ancestor
          tail = {}
          outer = { a: { b: 1 }, d: tail }
          error = error_from do
            outer.deep_transform_keys do
              outer[:a] = 5 if it == :b
              tail[:z] = outer if it == :b
              it
            end
          end

          assert_equal "[:d, :z] refers back to a hash or array that contains it", error.message
        end

        def test_deep_transform_values_names_the_key_it_followed_when_the_block_returns_the_hash
          root = { a: 1, b: nil }
          root[:b] = root

          assert_equal "[:b] refers back to a hash or array that contains it",
                       error_from { root.deep_transform_values { root } }.message
        end

        def test_deep_transform_values_names_the_index_it_followed_when_the_block_returns_the_array
          list = [1, nil]
          list[1] = list

          assert_equal "[:x, 1] refers back to a hash or array that contains it",
                       error_from { { x: list }.deep_transform_values { list } }.message
        end
      end
    end
  end
end
