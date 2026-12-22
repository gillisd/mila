require_relative "../../test_helper"

module Mila
  module Keepa
    class HistoryTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def subject
        @subject ||= History.from_keepa([1, 10, 2, 20])
      end

      def test_self_from_keepa
        expected_samples = [Sample.new(1, 10), Sample.new(2, 20)]

        assert_equal expected_samples, subject.samples
      end

      def test_self_from_keepa_with_type
        history = History.from_keepa([1, 10, 100, 2, 20, 200], sample_class: ShippedSample)
        expected_samples = [ShippedSample.new(1, 10, 100), ShippedSample.new(2, 20, 200)]

        assert_equal expected_samples, history.samples
      end

      def test_self_from_keepa_of_untracked_value
        untracked_history = History.from_keepa(nil)

        assert_empty untracked_history.samples
      end

      def test_self_from_keepa_names_a_row_of_the_wrong_length
        assert_equal "Keepa history of 3 numbers does not divide into records of 2",
                     error_from { History.from_keepa([8_373_840, 1999, 8_373_900]) }.message
      end

      def test_self_from_keepa_names_a_row_that_is_not_a_list
        assert_equal 'Keepa history must be a list of numbers, not "abc"',
                     error_from { History.from_keepa("abc") }.message
      end

      def test_self_from_keepa_rejects_a_type_without_a_slice_size
        assert_kind_of(ArgumentError, error_from { History.from_keepa([1, 2], sample_class: nil) })
      end

      def test_each
        values = subject.map(&:value)

        assert_equal [10, 20], values
      end

      def test_each_without_block
        assert_instance_of Enumerator, subject.each
      end

      def test_is_enumerable
        expected_sample = Sample.new(2, 20)
        largest_sample = subject.max_by(&:value)

        assert_equal expected_sample, largest_sample
      end
    end
  end
end
