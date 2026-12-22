require_relative "../../test_helper"

module Mila
  module CSV
    class HashTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      Point = Struct.new(:x, :y)
      Size = Data.define(:width)

      def test_to_csv
        assert_equal "id,total\n1,20\n", { id: 1, total: 20 }.to_csv
      end

      def test_to_csv_without_headers
        line = { id: 1, total: 20 }.to_csv(headers: false)

        assert_equal "1,20\n", line
      end

      def test_to_tsv
        assert_equal "id\ttotal\n1\t20\n", { id: 1, total: 20 }.to_tsv
      end

      def test_to_csv_table
        assert_equal [[:id], [1]], { id: 1 }.to_csv_table.to_a
      end

      def test_write_csv
        io = StringIO.new
        { id: 1 }.write_csv(io)

        assert_equal "id\n1\n", io.string
      end

      def test_empty_hash_raises
        assert_equal "first item {} has no fields to use as columns", error_from { {}.to_csv }.message
      end

      def test_struct_to_csv
        point = Point.new(1, 2)

        assert_equal "x,y\n1,2\n", point.to_csv
      end

      def test_data_to_csv
        size = Size.new(width: 3)

        assert_equal "width\n3\n", size.to_csv
      end

      def test_structs_write_one_row_each
        assert_equal "x,y\n1,2\n3,4\n", [Point.new(1, 2), Point.new(3, 4)].to_csv
      end

      def test_write_csv_returns_the_io
        io = StringIO.new
        returned_io = { id: 1 }.write_csv(io)

        assert_same(io, returned_io)
      end
    end
  end
end
