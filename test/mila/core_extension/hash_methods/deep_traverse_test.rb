require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DeepTraverseTest < ::Minitest::Test
        using Refinements::Hash

        def setup
          @hash = { person: { "name" => "Rob", tags: ["a", { b: 1 }] }, 3 => nil }
        end

        def test_deep_traverse_yields_key_value_and_path_parents_first
          expected = [
            [:person, @hash[:person], [:person]],
            ["name", "Rob", [:person, "name"]],
            [:tags, @hash[:person][:tags], [:person, :tags]],
            [0, "a", [:person, :tags, 0]],
            [1, { b: 1 }, [:person, :tags, 1]],
            [:b, 1, [:person, :tags, 1, :b]],
            [3, nil, [3]],
          ]

          assert_equal(expected, @hash.deep_traverse.map { |key, value, path, _parent| [key, value, path] })
        end

        def test_deep_traverse_yields_the_direct_parent
          found = @hash.deep_traverse.map { |key, value, _path, parent| value.equal?(parent[key]) }

          assert_equal [true] * 7, found
        end

        def test_deep_traverse_path_digs_to_the_value
          found = @hash.deep_traverse.map { |_key, value, path, _parent| value.equal?(@hash.dig(*path)) }

          assert_equal [true] * 7, found
        end

        def test_deep_traverse_yields_a_fresh_path_each_time
          paths = @hash.deep_traverse.map { |_key, _value, path, _parent| path }

          assert_equal paths.size, paths.uniq(&:object_id).size
        end

        def test_deep_traverse_returns_self_with_a_block
          assert_same(@hash, @hash.deep_traverse { |*| nil })
        end

        def test_deep_traverse_returns_an_enumerator_without_a_block
          assert_kind_of Enumerator, @hash.deep_traverse
        end

        def test_deep_traverse_enumerator_visits_every_entry
          assert_equal 7, @hash.deep_traverse.count
        end

        def test_deep_traverse_allows_replacing_values_through_the_parent
          @hash.deep_traverse do |key, value, _path, parent|
            parent[key] = value.upcase if value.is_a?(String)
          end

          assert_equal "ROB", @hash[:person]["name"]
        end

        def test_deep_traverse_allows_replacing_array_values_through_the_parent
          @hash.deep_traverse do |key, value, _path, parent|
            parent[key] = value.upcase if value.is_a?(String)
          end

          assert_equal "A", @hash[:person][:tags][0]
        end

        def test_deep_traverse_on_an_empty_hash_yields_nothing
          assert_empty({}.deep_traverse.to_a)
        end

        def test_deep_traverse_walks_a_value_replaced_through_the_parent
          hash = { a: { b: 1 } }
          paths = []
          hash.deep_traverse do |key, _value, path, parent|
            paths << path
            parent[key] = { c: 2 } if key == :a
          end

          assert_equal [[:a], [:a, :c]], paths
        end

        def test_deep_traverse_yields_the_replaced_value
          hash = { a: { b: 1 } }
          values = []
          hash.deep_traverse do |key, value, _path, parent|
            values << value
            parent[key] = { c: 2 } if key == :a
          end

          assert_equal [{ b: 1 }, 2], values
        end

        def test_deep_traverse_does_not_descend_into_empty_containers
          assert_equal([[:a], [:b]], { a: {}, b: [] }.deep_traverse.map { |_key, _value, path, _parent| path })
        end

        def test_deep_traverse_skips_an_entry_the_block_removes
          keys = []
          { a: 1, b: 2 }.deep_traverse do |key, _value, _path, parent|
            keys << key
            parent.delete(:b) if key == :a
          end

          assert_equal [:a], keys
        end

        def test_deep_traverse_skips_an_array_entry_the_block_removes
          paths = []
          { list: [1, 2] }.deep_traverse do |_key, value, path, parent|
            paths << path
            parent.pop if value == 1
          end

          assert_equal [[:list], [:list, 0]], paths
        end

        def test_deep_traverse_walks_arrays_by_position
          values = []
          { list: [1, 2, 3] }.deep_traverse do |_key, value, _path, parent|
            values << value
            parent.delete_at(0) if value == 1
          end

          assert_equal [[2, 3], 1, 3], values
        end

        def test_deep_traverse_walks_an_array_element_replaced_by_a_hash
          paths = []
          { list: [1] }.deep_traverse do |key, value, path, parent|
            paths << path
            parent[key] = { c: 2 } if value == 1
          end

          assert_equal [[:list], [:list, 0], [:list, 0, :c]], paths
        end

        def test_deep_traverse_yields_the_value_under_a_key_changed_to_equal_another
          first = [1]
          hash = { first => :x, [2] => :y }.merge!((1..10).to_h { ["pad#{it}", it] })
          first[0] = 2
          values = []
          hash.deep_traverse { |key, value, *| values << value if key.equal?(first) }

          assert_equal [:x], values
        end

        def test_deep_traverse_yields_both_entries_of_a_key_held_twice
          key = [1]
          hash = { key => :old }
          key[0] = 9
          hash[key] = :new
          values = []
          hash.deep_traverse { |held, value, *| values << value if held.equal?(key) }

          assert_equal %i[old new], values
        end

        def test_deep_traverse_yields_a_changed_key_equal_to_another_after_the_block_removes_that_one
          first = [1]
          second = [2]
          hash = { first => nil, second => nil }
          second[0] = 1
          keys = []
          hash.deep_traverse do |key, _, _, parent|
            keys << key
            parent.delete(key) if key.equal?(first)
          end

          assert_same second, keys.last
        end

        def test_deep_traverse_yields_its_own_value_for_a_changed_key_equal_to_another
          first = [1]
          second = [2]
          hash = { first => nil, second => nil }
          second[0] = 1
          values = []
          hash.deep_traverse do |key, value, _, parent|
            values << value if key.equal?(second)
            parent[key] = { x: 1 } if key.equal?(first)
          end

          assert_equal [nil], values
        end
      end
    end
  end
end
