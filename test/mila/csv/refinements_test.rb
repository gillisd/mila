require_relative "../../test_helper"

module Mila
  module CSV
    class RefinementsTest < ::Minitest::Test
      parallelize_me!

      using Mila::Refinements::CSV

      def records
        [{ name: "a", size: 1 }]
      end

      def test_array_to_csv
        assert_equal "name,size\na,1\n", records.to_csv
      end

      def test_array_to_tsv
        assert_equal "name\tsize\na\t1\n", records.to_tsv
      end

      def test_enumerator_to_csv
        assert_equal "name,size\na,1\n", records.each.to_csv
      end

      def test_set_to_csv
        unique_records = Set.new(records)

        assert_equal "name,size\na,1\n", unique_records.to_csv
      end

      def test_to_csv_writes_a_flat_array_as_one_line
        assert_equal "1,20\n", [1, 20].to_csv
      end
    end
  end
end
