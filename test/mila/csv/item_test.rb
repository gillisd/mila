require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class ItemTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)

      class Pairs
        attr_reader :keys, :values

        def initialize(keys, values:)
          @keys = keys
          @values = values
        end
      end

      def row
        ::CSV::Row.new(["x", "y"], [1, 2])
      end

      def test_structured_of_hash
        item = Item.new({ x: 1 })

        assert_predicate item, :structured?
      end

      def test_structured_of_array
        item = Item.new([1, 2])

        assert_predicate item, :structured?
      end

      def test_structured_of_struct
        point = Point.new(1, 2)
        item = Item.new(point)

        assert_predicate item, :structured?
      end

      def test_structured_of_unsupported_item
        item = Item.new(1)

        refute_predicate item, :structured?
      end

      def test_field_names_of_hash
        item = Item.new({ "x" => 1, y: 2 })

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_names_field_names_that_are_not_text
        assert_equal 'item {1 => "a"} has field names that are not text: [1]',
                     error_from { Item.new({ 1 => "a" }).field_names }.message
      end

      def test_field_names_of_array
        item = Item.new(["x", "y"])

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_of_struct
        point = Point.new(1, 2)
        item = Item.new(point)

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_of_data
        pixel = Pixel.new(1, 2)
        item = Item.new(pixel)

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_of_csv_row
        item = Item.new(row)

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_of_unsupported_item
        assert_raises(Error) { Item.new(1).field_names }
      end

      def test_values_of_hash
        item = Item.new({ x: 1, y: 2 })

        assert_equal [1, 2], item.values
      end

      def test_values_of_array
        item = Item.new([1, 2])

        assert_equal [1, 2], item.values
      end

      def test_values_of_struct
        point = Point.new(1, 2)
        item = Item.new(point)

        assert_equal [1, 2], item.values
      end

      def test_values_of_data
        pixel = Pixel.new(1, 2)
        item = Item.new(pixel)

        assert_equal [1, 2], item.values
      end

      def test_values_of_csv_row
        item = Item.new(row)

        assert_equal [1, 2], item.values
      end

      def test_pick_values_of_hash
        values = Item.new({ x: 1, y: 2 }).pick_values(:y, :x)

        assert_equal [2, 1], values
      end

      def test_pick_values_of_hash_with_string_keys
        values = Item.new({ "x" => 1, "y" => 2 }).pick_values(:y, :x)

        assert_equal [2, 1], values
      end

      def test_pick_values_of_struct
        point = Point.new(1, 2)
        values = Item.new(point).pick_values(:y, :x)

        assert_equal [2, 1], values
      end

      def test_pick_values_of_a_missing_name
        values = Item.new({ x: 1 }).pick_values(:y, :x)

        assert_equal [nil, 1], values
      end

      def test_values_names_an_unsupported_item
        assert_equal "cannot write nil (NilClass) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row",
                     error_from { Item.new(nil).values }.message
      end

      def test_values_raises_a_mila_error
        assert_kind_of(Mila::Error, error_from { Item.new(nil).values })
      end

      def test_positional_for_array
        item = Item.new([1, 2])

        assert_predicate item, :positional?
      end

      def test_not_positional_for_hash
        item = Item.new({ x: 1 })

        refute_predicate item, :positional?
      end

      def test_not_positional_for_csv_row
        item = Item.new(row)

        refute_predicate item, :positional?
      end

      def test_more_values_than_names_raises
        pairs = Pairs.new([:a], values: [1, 2])

        assert_equal "item #{pairs.inspect} has 1 field name but 2 values", error_from { Item.new(pairs) }.message
      end

      def test_fewer_values_than_names_raises
        pairs = Pairs.new([:a, :b], values: [1])

        assert_equal "item #{pairs.inspect} has 2 field names but 1 value", error_from { Item.new(pairs) }.message
      end

      def test_data_with_a_member_called_values_keeps_every_member
        series = Data.define(:id, :values).new(1, [7, 8])
        item = Item.new(series)

        assert_equal [1, "[7,8]"], item.values
      end

      def test_struct_with_a_member_called_headers_keeps_its_names
        response = Struct.new(:url, :headers).new("u", ["Accept", "Host"])
        item = Item.new(response)

        assert_equal [:url, :headers], item.field_names
      end

      def test_data_with_a_nil_member_called_keys_is_written
        record = Data.define(:name, :keys).new("u", nil)
        item = Item.new(record)

        assert_equal ["u", nil], item.values
      end
    end
  end
end
