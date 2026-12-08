require_relative "../../test_helper"

module Mila
  module CSV
    class RecordTest < ::Minitest::Test
      Point = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)

      def row
        ::CSV::Row.new(["x", "y"], [1, 2])
      end

      def test_fields_of_hash
        assert_predicate Record.new({ x: 1 }), :fields?
      end

      def test_fields_of_array
        assert_predicate Record.new([1, 2]), :fields?
      end

      def test_fields_of_struct
        assert_predicate Record.new(Point.new(1, 2)), :fields?
      end

      def test_fields_of_unsupported_item
        refute_predicate Record.new(1), :fields?
      end

      def test_header_values_of_hash
        assert_equal [:x, :y], Record.new({ "x" => 1, y: 2 }).header_values
      end

      def test_header_values_of_array
        assert_equal [:x, :y], Record.new(["x", "y"]).header_values
      end

      def test_header_values_of_struct
        assert_equal [:x, :y], Record.new(Point.new(1, 2)).header_values
      end

      def test_header_values_of_data
        assert_equal [:x, :y], Record.new(Pixel.new(1, 2)).header_values
      end

      def test_header_values_of_csv_row
        assert_equal [:x, :y], Record.new(row).header_values
      end

      def test_header_values_of_unsupported_item
        assert_raises(ArgumentError) { Record.new(1).header_values }
      end

      def test_values_of_hash
        assert_equal [1, 2], Record.new({ x: 1, y: 2 }).values
      end

      def test_values_of_array
        assert_equal [1, 2], Record.new([1, 2]).values
      end

      def test_values_of_struct
        assert_equal [1, 2], Record.new(Point.new(1, 2)).values
      end

      def test_values_of_data
        assert_equal [1, 2], Record.new(Pixel.new(1, 2)).values
      end

      def test_values_of_csv_row
        assert_equal [1, 2], Record.new(row).values
      end

      def test_values_at_of_hash
        assert_equal [2, 1], Record.new({ x: 1, y: 2 }).values_at(:y, :x)
      end

      def test_values_at_of_hash_with_string_keys
        assert_equal [2, 1], Record.new({ "x" => 1, "y" => 2 }).values_at(:y, :x)
      end

      def test_values_at_of_struct
        assert_equal [2, 1], Record.new(Point.new(1, 2)).values_at(:y, :x)
      end

      def test_values_at_of_a_missing_name
        assert_equal [nil, 1], Record.new({ x: 1 }).values_at(:y, :x)
      end

      def test_values_at_of_array
        assert_equal [1, 2], Record.new([1, 2]).values_at(:y, :x)
      end

      def test_values_of_unsupported_item
        assert_raises(ArgumentError) { Record.new(1).values }
      end

      def test_header_is_true_for_array
        assert_predicate Record.new([1, 2]), :header?
      end

      def test_header_is_false_for_hash
        refute_predicate Record.new({ x: 1 }), :header?
      end

      def test_header_is_false_for_csv_row
        refute_predicate Record.new(row), :header?
      end
    end
  end
end
