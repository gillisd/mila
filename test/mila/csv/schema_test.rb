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
      Team = Struct.new(:name, :members)
      Pupil = Struct.new(:name, :class)

      Compact = Struct.new(:x, :y) do
        def to_h
          super.compact
        end
      end

      Sparse = Data.define(:x, :y) do
        def to_h
          super.compact
        end
      end

      class Shouting < Hash
        def to_h
          super.transform_values(&:upcase)
        end
      end

      def values_after(first, object:)
        first_item = Item.new(first)
        pairs = Item.pairs_of(object)
        Schema.new(first_item).values_from(pairs)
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

        assert_equal [3, 4], values_after(first, object:)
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

      def test_hash_with_the_names_of_a_first_struct
        first = Point.new(1, 2)

        assert_equal [3, 4], values_after(first, object: { x: 3, y: 4 })
      end

      def test_record_after_a_nested_first_record
        assert_nil values_after({ a: { b: 1 } }, object: { a: { b: 2 } })
      end

      def test_flat_record_after_a_nested_first_record
        assert_nil values_after({ a: { b: 1 } }, object: { a: 2 })
      end

      def test_struct_that_reads_its_fields_its_own_way
        first = Compact.new(1, 2)
        object = Compact.new(nil, 3)

        assert_nil values_after(first, object:)
      end

      def test_data_that_reads_its_fields_its_own_way
        first = Sparse.new(1, 2)
        object = Sparse.new(nil, 3)

        assert_nil values_after(first, object:)
      end

      def test_hash_that_reads_its_fields_its_own_way_is_read_that_way
        first = Shouting.new.merge(a: "x")
        object = Shouting.new.merge(a: "y")

        assert_equal ["Y"], values_after(first, object:)
      end

      def test_struct_with_a_member_called_members
        first = Team.new("a", 3)
        object = Team.new("b", 4)

        assert_equal ["b", 4], values_after(first, object:)
      end

      def test_struct_with_a_member_called_class
        first = Pupil.new("a", "3b")
        object = Pupil.new("b", "4c")

        assert_equal ["b", "4c"], values_after(first, object:)
      end

      def test_hash_with_a_key_that_is_equal_but_named_otherwise
        assert_nil values_after({ 1 => "a" }, object: { 1.0 => "b" })
      end

      def test_csv_row_with_a_header_that_is_equal_but_named_otherwise
        first = ::CSV::Row.new([1], ["a"])
        object = ::CSV::Row.new([1.0], ["b"])

        assert_nil values_after(first, object:)
      end
    end
  end
end
