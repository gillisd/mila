require_relative "../../test_helper"

module Mila
  module CSV
    class RefinementsTest < ::Minitest::Test
      using Refinements::Enumerable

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
        assert_equal "name,size\na,1\n", Set.new(records).to_csv
      end
    end
  end
end
