require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class BranchTest < ::Minitest::Test
        parallelize_me!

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
          keys = Branch.list_keys({ a: 1 })

          assert_equal [:a], keys
        end

        def test_list_keys_of_an_array
          keys = Branch.list_keys([5, 6])

          assert_equal [0, 1], keys
        end

        def test_list_keys_of_a_leaf
          keys = Branch.list_keys(1)

          assert_equal [], keys
        end

        def test_holds_key_refuses_an_index_past_the_end
          holds_key = Branch.holds_key?([5], key: 1)

          refute holds_key
        end

        def test_holds_key_takes_a_key_with_a_nil_value
          holds_key = Branch.holds_key?({ a: nil }, key: :a)

          assert holds_key
        end

        def test_holds_branch_refuses_a_missing_key_without_calling_the_default_proc
          calls = 0
          hash = Hash.new { calls += 1 }

          refute Branch.holds_branch?(hash, key: :missing) || calls.positive?
        end

        def test_list_from_a_leaf
          branches = Branch.list_from(1)

          assert_equal [], branches
        end

        def test_list_from_ends_with_the_nested_branch
          inner = [1]
          branches = Branch.list_from({ a: inner })

          assert_same inner, branches.last
        end

        def test_list_from_lists_a_branch_reached_twice_once
          shared = { x: 1 }
          branches = Branch.list_from({ a: shared, b: [shared] })

          assert_equal 3, branches.size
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
      end
    end
  end
end
