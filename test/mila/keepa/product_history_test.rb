require_relative "../../test_helper"

module Mila
  module Keepa
    class ProductHistoryTest < ::Minitest::Test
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
        assert_equal Sample.new(7_996_580, -1), history.amazon.first
      end

      def test_self_from_keepa_new_offer
        assert_equal 12, history.new_offer.count
      end

      def test_self_from_keepa_used_offer
        assert_equal 1, history.used_offer.count
      end

      def test_self_from_keepa_sales_rank
        assert_equal Sample.new(8_374_383, 299), history.sales_rank.to_a.last
      end

      def test_self_from_keepa_of_untracked_values
        assert_empty ProductHistory.from_keepa([]).amazon.records
      end

      def test_self_from_keepa_names_csv_that_is_not_a_list
        assert_equal 'Keepa csv must be a list of histories, not "abc"',
                     error_from { ProductHistory.from_keepa("abc") }.message
      end

      def test_self_from_keepa_of_nil_has_empty_histories
        assert_equal [], ProductHistory.from_keepa(nil).amazon.to_a
      end
    end
  end
end
