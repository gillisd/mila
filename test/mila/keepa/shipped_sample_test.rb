require_relative "../../test_helper"

module Mila
  module Keepa
    class ShippedSampleTest < ::Minitest::Test
      parallelize_me!

      def subject
        @subject ||= ShippedSample.new(4_891_940, 1999, 399)
      end

      def test_self_slice_size
        assert_equal 3, ShippedSample.slice_size
      end

      def test_value
        assert_equal 1999, subject.value
      end

      def test_shipping
        assert_equal 399, subject.shipping
      end

      def test_timestamp
        expected_time = ::Time.utc(2020, 4, 20, 4, 20)

        assert_equal expected_time, subject.timestamp
      end
    end
  end
end
