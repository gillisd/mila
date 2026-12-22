require_relative "../../test_helper"

module Mila
  module Keepa
    class ProductHistoryTest < ::Minitest::Test
      parallelize_me!

      include ::Mila::Testing::Subject
      include Support::Rescue

      subject do
        fixture = load_fixture "keepacache.json", format: :string
        Response
          .parse(fixture)
          .product
          .csv
      end

      def history
        @history ||= ProductHistory.from_keepa(subject)
      end

      def test_self_from_keepa
        assert_instance_of ProductHistory, history
      end

      def test_self_from_keepa_amazon
        expected_sample = Sample.new(7_996_580, -1)

        assert_equal expected_sample, history.amazon.first
      end

      def test_self_from_keepa_sales_rank
        expected_sample = Sample.new(8_374_383, 299)

        assert_equal expected_sample, history.sales_rank.to_a.last
      end

      def test_self_from_keepa_of_untracked_values
        untracked_history = ProductHistory.from_keepa([])

        assert_empty untracked_history.amazon.samples
      end

      def test_self_from_keepa_names_csv_that_is_not_a_list
        assert_equal 'Keepa csv must be a list of histories, not "abc"',
                     error_from { ProductHistory.from_keepa("abc") }.message
      end

      def test_self_from_keepa_of_nil_has_empty_histories
        untracked_history = ProductHistory.from_keepa(nil)

        assert_equal [], untracked_history.amazon.to_a
      end
    end
  end
end
