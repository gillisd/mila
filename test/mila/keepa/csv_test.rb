require_relative "../../test_helper"

module Mila
  module Keepa
    class CSVTest < ::Minitest::Test
      include ::Mila::Testing::Support
      include ::Mila::Testing::Support::Fixtures

      subject do
        fixture = load_fixture "keepacache.json", format: :string
        Response
          .parse(fixture)
          .product
          .csv
      end

      def csv
        @csv ||= CSV.from_keepa(subject)
      end

      def test_is_array
        assert_instance_of Array, subject
      end

      def test_size
        assert_equal 36, subject.size
      end

      def test_new_row_size
        assert_equal 24, subject[1].size
      end

      def test_self_from_keepa
        assert_instance_of CSV, csv
      end

      def test_self_from_keepa_amazon
        assert_equal Double.new(7_996_580, -1), csv.amazon.first
      end

      def test_self_from_keepa_new
        assert_equal 12, csv.new.count
      end

      def test_self_from_keepa_used
        assert_equal 1, csv.used.count
      end

      def test_self_from_keepa_bsr
        assert_equal Double.new(8_374_383, 299), csv.bsr.to_a.last
      end

      def test_self_from_keepa_of_untracked_values
        assert_empty CSV.from_keepa([]).amazon.records
      end

      def test_mapping_names_the_members
        assert_equal(CSV.members, CSV::MAPPING.values.map { it[:name] })
      end
    end
  end
end
