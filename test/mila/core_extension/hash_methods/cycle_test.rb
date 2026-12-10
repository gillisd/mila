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

        def test_deep_transform_values_converts_the_hash_as_it_was_before_the_block_made_a_cycle
          hash = { a: 1, b: { x: 2 } }
          converted = hash.deep_transform_values do
            hash[:b][:c] = hash if it == 1
            it * 10
          end

          assert_equal({ a: 10, b: { x: 20 } }, converted)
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

        def test_deep_transform_keys_converts_the_hash_as_it_was_before_the_block_made_a_cycle
          hash = { a: { b: 1 } }
          converted = hash.deep_transform_keys do
            hash[:a][:c] = hash if it == :a
            it.to_s
          end

          assert_equal({ "a" => { "b" => 1 } }, converted)
        end

        def test_deep_symbolize_keys_raises
          assert_raises(CycleError) { @cyclic.deep_symbolize_keys }
        end

        def test_cyclic_array_raises
          cyclic_array = []
          cyclic_array << cyclic_array

          assert_raises(CycleError) { { a: [cyclic_array] }.deep_dup }
        end

        def test_cycle_error_is_a_mila_error
          assert_equal Mila::Error, CycleError.superclass
        end

        def test_deep_traverse_raises_when_it_enters_a_hash_it_is_inside_however_shallow
          root = { a: { a: 1 } }
          original = root[:a]
          calls = 0
          error = error_from do
            root.deep_traverse do |_, _, path, parent|
              parent[:a] = root if path == [:a] && (calls += 1) == 1
              parent[:a] = original if path == [:a, :a]
            end
          end

          assert_kind_of CycleError, error
        end

        def test_deep_traverse_raises_for_a_cycle_under_a_key_changed_after_insertion
          key = [1]
          hash = { key => { v: nil } }
          hash[key][:v] = hash
          key << 2

          assert_raises(CycleError) { hash.deep_traverse { nil } }
        end

        def test_deep_traverse_raises_for_a_cycle_under_a_key_changed_to_equal_another
          first = [1]
          hash = { first => nil, [2] => :y }.merge!((1..10).to_h { ["pad#{it}", it] })
          hash[first] = hash
          first[0] = 2

          assert_raises(CycleError) { hash.deep_traverse { nil } }
        end

        def test_deep_traverse_raises_for_a_cycle_under_the_earlier_entry_of_a_key_held_twice
          key = [1]
          hash = { key => nil }
          hash[key] = hash
          key[0] = 9
          hash[key] = :leaf

          assert_raises(CycleError) { hash.deep_traverse { nil } }
        end
      end
    end
  end
end
