require_relative "../../test_helper"

module Mila
  module Keepa
    class SampleTest < ::Minitest::Test
      parallelize_me!

      def subject
        @subject ||= Sample.new(4_891_940, 1999)
      end

      def test_self_slice_size
        assert_equal 2, Sample.slice_size
      end

      def test_timestamp
        expected_time = ::Time.utc(2020, 4, 20, 4, 20)

        assert_equal expected_time, subject.timestamp
      end
    end
  end
end
