require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class CycleTest < ::Minitest::Test
        include Support::Rescue

        using Refinements::Hash

        def setup
          @cyclic = {}
          @cyclic[:a] = @cyclic
        end

        def test_deep_dup_raises
          assert_raises(CycleError) { @cyclic.deep_dup }
        end

        def test_deep_transform_keys_raises
          assert_raises(CycleError) { @cyclic.deep_transform_keys(&:to_s) }
        end

        def test_deep_transform_keys_bang_raises
          assert_raises(CycleError) { @cyclic.deep_transform_keys!(&:to_s) }
        end

        def test_deep_transform_values_raises
          assert_raises(CycleError) { @cyclic.deep_transform_values(&:itself) }
        end

        def test_deep_transform_values_bang_raises
          assert_raises(CycleError) { @cyclic.deep_transform_values!(&:itself) }
        end

        def test_deep_traverse_raises
          assert_raises(CycleError) { @cyclic.deep_traverse { nil } }
        end

        def test_deep_traverse_enumerator_raises
          assert_raises(CycleError) { @cyclic.deep_traverse.to_a }
        end

        def test_deep_merge_raises_for_a_cyclic_receiver
          assert_raises(CycleError) { @cyclic.deep_merge(@cyclic) }
        end

        def test_deep_merge_takes_a_cyclic_argument_where_only_one_side_repeats
          assert_same @cyclic, { a: {} }.deep_merge(@cyclic)[:a][:a]
        end

        def test_deep_merge_takes_a_cyclic_receiver_where_only_one_side_repeats
          assert_equal 1, @cyclic.deep_merge(a: { b: 1 })[:a][:b]
        end

        def test_deep_merge_takes_a_cyclic_argument_it_never_follows
          assert_same @cyclic, { b: 1 }.deep_merge(@cyclic)[:a]
        end

        def test_deep_merge_names_the_path_of_a_cyclic_receiver
          assert_equal "[:a] refers back to a hash or array that contains it",
                       error_from { @cyclic.deep_merge(@cyclic) }.message
        end

        def test_deep_merge_takes_a_deeply_nested_hash
          deep = 0
          6000.times { deep = { a: deep } }

          assert_equal 1, deep.deep_merge(b: 1)[:b]
        end

        def test_deep_merge_follows_only_the_shared_keys_of_a_shared_tree
          shared = { x: 1 }
          40.times { shared = { l: shared, r: shared } }

          assert_equal 1, Timeout.timeout(2) { shared.deep_merge(z: 1) }[:z]
        end

        def test_deep_traverse_raises_for_a_cycle_the_block_makes
          hash = { a: { b: 1 } }

          assert_raises(CycleError) { hash.deep_traverse { |key, _, _, parent| parent[key] = hash if key == :b } }
        end

        def test_deep_transform_values_raises_for_a_cycle_the_block_makes_ahead_of_it
          hash = { a: 1, b: { x: 2 } }

          assert_raises(CycleError) do
            hash.deep_transform_values do
              hash[:b][:c] = hash if it == 1
              it
            end
          end
        end

        def test_deep_transform_values_bang_refuses_a_block_that_makes_a_cycle
          hash = { a: [1, 2] }

          assert_raises(ArgumentError) do
            hash.deep_transform_values! do
              hash[:a] << hash[:a] if it == 1
              it
            end
          end
        end

        def test_deep_transform_keys_raises_for_a_cycle_the_block_makes
          hash = { a: { b: 1 } }

          assert_raises(CycleError) do
            hash.deep_transform_keys do
              hash[:a][:c] = hash if it == :a
              it
            end
          end
        end

        def test_deep_symbolize_keys_raises
          assert_raises(CycleError) { @cyclic.deep_symbolize_keys }
        end

        def test_message_names_the_path_back
          assert_equal "[:a] refers back to a hash or array that contains it", error_from { @cyclic.deep_dup }.message
        end

        def test_cyclic_array_raises
          cyclic_array = []
          cyclic_array << cyclic_array

          assert_raises(CycleError) { { a: [cyclic_array] }.deep_dup }
        end

        def test_cycle_error_is_a_mila_error
          assert_equal Mila::Error, CycleError.superclass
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
          inner = { b: 1, c: 0 }
          outer = { a: inner }
          error = error_from do
            outer.deep_traverse do |key, *|
              outer[:a] = 5 if key == :b
              inner[:c] = outer if key == :b
            end
          end

          assert_equal "[:a, :c] refers back to a hash or array that contains it", error.message
        end

        def test_deep_transform_keys_names_the_keys_it_followed_when_the_block_moves_an_ancestor
          inner = { b: 1, c: 0 }
          outer = { a: inner }
          error = error_from do
            outer.deep_transform_keys do
              outer[:a] = 5 if it == :b
              inner[:c] = outer if it == :b
              it
            end
          end

          assert_equal "[:a, :c] refers back to a hash or array that contains it", error.message
        end
      end
    end
  end
end
