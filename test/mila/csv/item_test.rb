require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class ItemTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)

      def row
        ::CSV::Row.new(["x", "y"], [1, 2])
      end

      def test_shape_of_hash
        item = Item.new({ x: 1 })

        assert_equal :record, item.shape
      end

      def test_shape_of_struct
        point = Point.new(1, 2)
        item = Item.new(point)

        assert_equal :record, item.shape
      end

      def test_shape_of_data
        pixel = Pixel.new(1, 2)
        item = Item.new(pixel)

        assert_equal :record, item.shape
      end

      def test_shape_of_csv_row
        item = Item.new(row)

        assert_equal :record, item.shape
      end

      def test_shape_of_array
        item = Item.new([1, 2])

        assert_equal :row, item.shape
      end

      def test_shape_of_anything_else
        item = Item.new(1)

        assert_equal :value, item.shape
      end

      def test_field_names_of_hash
        item = Item.new({ "x" => 1, y: 2 })

        assert_equal [:x, :y], item.field_names
      end

      def test_field_names_that_are_not_text_are_named_as_written
        item = Item.new({ 1 => "a", nil => "b" })

        assert_equal [:"1", :""], item.field_names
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

      def test_field_names_of_array
        item = Item.new(["x", "y"])

        assert_nil item.field_names
      end

      def test_field_names_of_value
        item = Item.new(1)

        assert_nil item.field_names
      end

      def test_repeated_field_name_raises
        assert_equal 'item {"x" => 1, x: 2} has the field name :x more than once',
                     error_from { Item.new({ "x" => 1, x: 2 }) }.message
      end

      def test_csv_row_that_repeats_a_header_raises
        repeated = ::CSV::Row.new(["x", "x"], [1, 2])

        assert_raises(Error) { Item.new(repeated) }
      end

      def test_cells_of_array
        item = Item.new([1, [2, 3]])

        assert_equal [1, "[2,3]"], item.cells
      end

      def test_cell_of_value
        item = Item.new(1)

        assert_equal 1, item.cell
      end

      def test_cell_of_set
        item = Item.new(Set[1, 2])

        assert_equal "[1,2]", item.cell
      end

      def test_pick_cells_of_hash
        cells = Item.new({ x: 1, y: 2 }).pick_cells([:y, :x])

        assert_equal [2, 1], cells
      end

      def test_pick_cells_of_hash_with_string_keys
        cells = Item.new({ "x" => 1, "y" => 2 }).pick_cells([:y, :x])

        assert_equal [2, 1], cells
      end

      def test_pick_cells_of_struct
        point = Point.new(1, 2)
        cells = Item.new(point).pick_cells([:y, :x])

        assert_equal [2, 1], cells
      end

      def test_pick_cells_of_csv_row
        cells = Item.new(row).pick_cells([:y, :x])

        assert_equal [2, 1], cells
      end

      def test_pick_cells_of_a_missing_name
        cells = Item.new({ x: 1 }).pick_cells([:y, :x])

        assert_equal [nil, 1], cells
      end

      def test_find_extra_names
        names = Item.new({ x: 1, y: 2 }).find_extra_names([:x])

        assert_equal [:y], names
      end

      def test_find_extra_names_takes_nil_for_a_nested_record
        names = Item.new({ buyer: nil }).find_extra_names([:"buyer.name"])

        assert_empty names
      end

      def test_find_extra_names_takes_an_empty_hash_for_a_nested_record
        names = Item.new({ buyer: {} }).find_extra_names([:"buyer.name"])

        assert_empty names
      end

      def test_data_with_a_member_called_values_keeps_every_member
        series = Data.define(:id, :values).new(1, [7, 8])
        item = Item.new(series)

        assert_equal [1, "[7,8]"], item.pick_cells([:id, :values])
      end

      def test_struct_with_a_member_called_headers_keeps_its_names
        response = Struct.new(:url, :headers).new("u", ["Accept", "Host"])
        item = Item.new(response)

        assert_equal [:url, :headers], item.field_names
      end

      def test_data_with_a_nil_member_called_keys_is_written
        record = Data.define(:name, :keys).new("u", nil)
        item = Item.new(record)

        assert_equal ["u", nil], item.pick_cells([:name, :keys])
      end
    end
  end
end
