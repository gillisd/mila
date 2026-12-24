require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class SchemaTest < ::Minitest::Test
      parallelize_me!

      Point = Struct.new(:x, :y)
      Spot = Struct.new(:x, :y)
      Pixel = Data.define(:x, :y)
      Series = Data.define(:id, :values)

      def values_after(first, object:)
        first_item = Item.new(first)
        Schema.new(first_item).values_of(object)
      end

      def test_hash_with_the_same_keys
        assert_equal [3, 4], values_after({ a: 1, b: 2 }, object: { a: 3, b: 4 })
      end

      def test_hash_with_the_same_string_keys
        assert_equal [3], values_after({ "a" => 1 }, object: { "a" => 3 })
      end

      def test_hash_keeps_a_nil_value
        assert_equal [3, nil], values_after({ a: 1, b: 2 }, object: { a: 3, b: nil })
      end

      def test_hash_in_another_order
        assert_nil values_after({ a: 1, b: 2 }, object: { b: 4, a: 3 })
      end

      def test_hash_missing_a_key
        assert_nil values_after({ a: 1, b: 2 }, object: { a: 3 })
      end

      def test_hash_with_an_extra_key
        assert_nil values_after({ a: 1 }, object: { a: 3, c: 5 })
      end

      def test_hash_with_symbol_keys_after_string_keys
        assert_nil values_after({ "a" => 1 }, object: { a: 3 })
      end

      def test_hash_with_a_nested_hash
        assert_nil values_after({ a: 1 }, object: { a: { b: 2 } })
      end

      def test_hash_with_an_array
        assert_nil values_after({ a: 1 }, object: { a: [1, 2] })
      end

      def test_hash_with_a_set
        object = { a: Set[1] }

        assert_nil values_after({ a: 1 }, object:)
      end

      def test_hash_with_a_data_object
        object = { a: Pixel.new(1, 2) }

        assert_nil values_after({ a: 1 }, object:)
      end

      def test_hash_with_a_range
        assert_nil values_after({ a: 1 }, object: { a: 1..2 })
      end

      def test_hash_with_a_string
        assert_equal ["x"], values_after({ a: 1 }, object: { a: "x" })
      end

      def test_hash_with_a_struct
        object = { a: Point.new(1, 2) }

        assert_nil values_after({ a: 1 }, object:)
      end

      def test_struct_of_the_same_class
        first = Point.new(1, 2)
        object = Point.new(3, 4)

        assert_equal [3, 4], values_after(first, object:)
      end

      def test_struct_of_another_class_with_the_same_members
        first = Point.new(1, 2)
        object = Spot.new(3, 4)

        assert_nil values_after(first, object:)
      end

      def test_data_of_the_same_class
        first = Pixel.new(1, 2)
        object = Pixel.new(3, 4)

        assert_equal [3, 4], values_after(first, object:)
      end

      def test_data_with_a_member_called_values
        first = Series.new(1, 2)
        object = Series.new(3, 4)

        assert_equal [3, 4], values_after(first, object:)
      end

      def test_csv_row_with_the_same_headers
        first = ::CSV::Row.new(%w[a b], [1, 2])
        object = ::CSV::Row.new(%w[a b], [3, 4])

        assert_equal [3, 4], values_after(first, object:)
      end

      def test_csv_row_with_other_headers
        first = ::CSV::Row.new(%w[a b], [1, 2])
        object = ::CSV::Row.new(%w[a c], [3, 4])

        assert_nil values_after(first, object:)
      end

      def test_hash_after_a_struct
        first = Point.new(1, 2)

        assert_nil values_after(first, object: { x: 3, y: 4 })
      end

      def test_record_after_a_nested_first_record
        assert_nil values_after({ a: { b: 1 } }, object: { a: { b: 2 } })
      end

      def test_flat_record_after_a_nested_first_record
        assert_nil values_after({ a: { b: 1 } }, object: { a: 2 })
      end

      def test_array_after_a_row
        assert_nil values_after([1, 2], object: [3, 4])
      end

      def test_value_after_a_value
        assert_nil values_after(1, object: 2)
      end
    end
  end
end
