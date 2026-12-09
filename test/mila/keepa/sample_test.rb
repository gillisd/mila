require_relative "../../test_helper"

module Mila
  module Keepa
    class SampleTest < ::Minitest::Test
      def subject
        @subject ||= Sample.new(4_891_940, 1999)
      end

      def test_self_slice_size
        assert_equal 2, Sample.slice_size
      end

      def test_kts
        assert_equal 4_891_940, subject.keepa_minute
      end

      def test_value
        assert_equal 1999, subject.value
      end

      def test_timestamp
        assert_equal ::Time.utc(2020, 4, 20, 4, 20), subject.timestamp
      end
    end
  end
end
