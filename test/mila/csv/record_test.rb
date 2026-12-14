require_relative "../../test_helper"

module Mila
  module CSV
    class RecordTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Point = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)

      def row
        ::CSV::Row.new(["x", "y"], [1, 2])
      end

      def test_structured_of_hash
        assert_predicate Record.new({ x: 1 }), :structured?
      end

      def test_structured_of_array
        assert_predicate Record.new([1, 2]), :structured?
      end

      def test_structured_of_struct
        assert_predicate Record.new(Point.new(1, 2)), :structured?
      end

      def test_structured_of_unsupported_item
        refute_predicate Record.new(1), :structured?
      end

      def test_header_values_of_hash
        assert_equal [:x, :y], Record.new({ "x" => 1, y: 2 }).header_values
      end

      def test_header_values_names_field_names_that_are_not_text
        assert_equal 'item {1 => "a"} has field names that are not text: [1]',
                     error_from { Record.new({ 1 => "a" }).header_values }.message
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
        assert_raises(Error) { Record.new(1).header_values }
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

      def test_values_names_an_unsupported_item
        assert_equal "cannot write nil (NilClass) as a CSV row; expected a Hash, Array, Struct, Data or CSV::Row",
                     error_from { Record.new(nil).values }.message
      end

      def test_values_raises_a_mila_error
        assert_kind_of(Mila::Error, error_from { Record.new(nil).values })
      end

      def test_values_of_an_item_that_only_deconstructs_keys
        item = Object.new.tap { it.define_singleton_method(:deconstruct_keys) { |_| { a: 1 } } }

        assert_equal [1], Record.new(item).values
      end

      def test_positional_for_array
        assert_predicate Record.new([1, 2]), :positional?
      end

      def test_not_positional_for_hash
        refute_predicate Record.new({ x: 1 }), :positional?
      end

      def test_not_positional_for_csv_row
        refute_predicate Record.new(row), :positional?
      end
    end
  end
end
