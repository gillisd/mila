require_relative "../../test_helper"

module Mila
  module Keepa
    class HistoryTest < ::Minitest::Test
      def subject
        @subject ||= History.from_keepa([1, 10, 2, 20])
      end

      def test_self_from_keepa
        assert_equal [Double.new(1, 10), Double.new(2, 20)], subject.records
      end

      def test_self_from_keepa_with_type
        history = History.from_keepa([1, 10, 100, 2, 20, 200], type: Triple)

        assert_equal [Triple.new(1, 10, 100), Triple.new(2, 20, 200)], history.records
      end

      def test_self_from_keepa_of_untracked_value
        assert_empty History.from_keepa(nil).records
      end

      def test_each
        assert_equal [10, 20], subject.map(&:value)
      end

      def test_each_without_block
        assert_instance_of Enumerator, subject.each
      end

      def test_is_enumerable
        assert_equal Double.new(2, 20), subject.max_by(&:value)
      end
    end
  end
end
