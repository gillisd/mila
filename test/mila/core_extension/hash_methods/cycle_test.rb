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

        def test_deep_merge_raises_for_a_cyclic_argument
          assert_raises(CycleError) { {}.deep_merge(@cyclic) }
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

        def test_deep_traverse_yields_nothing_before_raising
          calls = 0
          error_from { @cyclic.deep_traverse { calls += 1 } }

          assert_equal 0, calls
        end

        def test_cycle_error_is_a_mila_error
          assert_equal Mila::Error, CycleError.superclass
        end
      end
    end
  end
end
