require_relative "../../test_helper"

module Mila
  module Keepa
    class TripleTest < ::Minitest::Test
      def subject
        @subject ||= Triple.new(4_891_940, 1999, 399)
      end

      def test_self_slice_size
        assert_equal 3, Triple.slice_size
      end

      def test_value
        assert_equal 1999, subject.value
      end

      def test_aux_value
        assert_equal 399, subject.aux_value
      end

      def test_timestamp
        assert_equal ::Time.utc(2020, 4, 20, 4, 20), subject.timestamp
      end
    end
  end
end
