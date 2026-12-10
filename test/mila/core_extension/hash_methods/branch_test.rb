require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class BranchTest < ::Minitest::Test
        def test_case_equality_takes_a_hash
          assert_operator Branch, :===, {}
        end

        def test_case_equality_takes_an_array
          assert_operator Branch, :===, []
        end

        def test_case_equality_refuses_a_basic_object
          refute_operator Branch, :===, BasicObject.new
        end

        def test_list_keys_of_a_hash
          assert_equal [:a], Branch.list_keys({ a: 1 })
        end

        def test_list_keys_of_an_array
          assert_equal [0, 1], Branch.list_keys([5, 6])
        end

        def test_list_keys_of_a_leaf
          assert_equal [], Branch.list_keys(1)
        end

        def test_holds_key_refuses_an_index_past_the_end
          refute Branch.holds_key?([5], key: 1)
        end

        def test_holds_key_takes_a_key_with_a_nil_value
          assert Branch.holds_key?({ a: nil }, key: :a)
        end

        def test_list_from_a_leaf
          assert_equal [], Branch.list_from(1)
        end

        def test_list_from_ends_with_the_nested_branch
          inner = [1]

          assert_same inner, Branch.list_from({ a: inner }).last
        end

        def test_list_from_lists_a_branch_reached_twice_once
          shared = { x: 1 }

          assert_equal 3, Branch.list_from({ a: shared, b: [shared] }).size
        end

        def test_list_from_visits_a_shared_branch_once
          shared = { x: 1 }
          40.times { shared = { l: shared, r: shared } }

          assert_equal 41, Timeout.timeout(2) { Branch.list_from(shared) }.size
        end

        def test_list_from_raises_for_a_cycle
          cyclic = [1]
          cyclic << { back: cyclic }

          assert_raises(CycleError) { Branch.list_from(cyclic) }
        end

        def test_find_key_prefers_the_key_holding_the_value_over_the_value_as_a_key
          inner = {}
          hash = {}.compare_by_identity
          hash[inner] = 1
          hash[:x] = inner

          assert_equal :x, Branch.find_key(hash, value: inner)
        end
      end
    end
  end
end
