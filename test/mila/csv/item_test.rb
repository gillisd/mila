require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class ItemTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)
      Pairs = Data.define(:keys, :values)

      def row
        ::CSV::Row.new(["x", "y"], [1, 2])
      end

      def test_structured_of_hash
        assert_predicate Item.new({ x: 1 }), :structured?
      end

      def test_structured_of_array
        assert_predicate Item.new([1, 2]), :structured?
      end

      def test_structured_of_struct
        point = Point.new(1, 2)

        assert_predicate Item.new(point), :structured?
      end

      def test_structured_of_unsupported_item
        refute_predicate Item.new(1), :structured?
      end

      def test_field_names_of_hash
        assert_equal [:x, :y], Item.new({ "x" => 1, y: 2 }).field_names
      end

      def test_field_names_names_field_names_that_are_not_text
        assert_equal 'item {1 => "a"} has field names that are not text: [1]',
                     error_from { Item.new({ 1 => "a" }).field_names }.message
      end

      def test_field_names_of_array
        assert_equal [:x, :y], Item.new(["x", "y"]).field_names
      end

      def test_field_names_of_struct
        assert_equal [:x, :y], Item.new(Point.new(1, 2)).field_names
      end

      def test_field_names_of_data
        assert_equal [:x, :y], Item.new(Pixel.new(1, 2)).field_names
      end

      def test_field_names_of_csv_row
        assert_equal [:x, :y], Item.new(row).field_names
      end

      def test_field_names_of_unsupported_item
        assert_raises(Error) { Item.new(1).field_names }
      end

      def test_values_of_hash
        assert_equal [1, 2], Item.new({ x: 1, y: 2 }).values
      end

      def test_values_of_array
        assert_equal [1, 2], Item.new([1, 2]).values
      end

      def test_values_of_struct
        assert_equal [1, 2], Item.new(Point.new(1, 2)).values
      end

      def test_values_of_data
        assert_equal [1, 2], Item.new(Pixel.new(1, 2)).values
      end

      def test_values_of_csv_row
        assert_equal [1, 2], Item.new(row).values
      end

      def test_pick_values_of_hash
        assert_equal [2, 1], Item.new({ x: 1, y: 2 }).pick_values(:y, :x)
      end

      def test_pick_values_of_hash_with_string_keys
        assert_equal [2, 1], Item.new({ "x" => 1, "y" => 2 }).pick_values(:y, :x)
      end

      def test_pick_values_of_struct
        assert_equal [2, 1], Item.new(Point.new(1, 2)).pick_values(:y, :x)
      end

      def test_pick_values_of_a_missing_name
        assert_equal [nil, 1], Item.new({ x: 1 }).pick_values(:y, :x)
      end

      def test_values_names_an_unsupported_item
        assert_equal "cannot write nil (NilClass) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row",
                     error_from { Item.new(nil).values }.message
      end

      def test_values_raises_a_mila_error
        assert_kind_of(Mila::Error, error_from { Item.new(nil).values })
      end

      def test_positional_for_array
        assert_predicate Item.new([1, 2]), :positional?
      end

      def test_not_positional_for_hash
        refute_predicate Item.new({ x: 1 }), :positional?
      end

      def test_not_positional_for_csv_row
        refute_predicate Item.new(row), :positional?
      end

      def test_more_values_than_names_raises
        pairs = Pairs.new([:a], [1, 2])

        assert_equal "item #{pairs.inspect} has 1 field name but 2 values", error_from { Item.new(pairs) }.message
      end

      def test_fewer_values_than_names_raises
        pairs = Pairs.new([:a, :b], [1])

        assert_equal "item #{pairs.inspect} has 2 field names but 1 value", error_from { Item.new(pairs) }.message
      end
    end
  end
end
