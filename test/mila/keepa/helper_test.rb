require "time"
require_relative "../../test_helper"

module Mila
  module Keepa
    class HelperTest < ::Minitest::Test
      def time
        ::Time.parse("2020-04-20T04:20Z")
      end

      def test_self_to_kts_of_time
        assert_equal 4_891_940, Helper.to_kts(time)
      end

      def test_self_to_kts_of_datetime
        assert_equal 4_891_940, Helper.to_kts(time.to_datetime)
      end

      def test_self_to_kts_of_date
        date = ::Date.new(2020, 4, 20)

        assert_equal Helper.to_kts(date.to_time), Helper.to_kts(date)
      end

      def test_self_to_kts_of_the_epoch
        assert_equal 0, Helper.to_kts(::Time.utc(2011, 1, 1))
      end

      def test_self_at_kts
        assert_equal time, Helper.at_kts(4_891_940)
      end

      def test_self_at_kts_returns_a_time
        assert_instance_of ::Time, Helper.at_kts(0)
      end
    end
  end
end
