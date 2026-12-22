require_relative "../../../test_helper"

module Mila
  module Minitest
    module Retryable
      class RetrySpecificationTest < ::Minitest::Test
        parallelize_me!

        Named = Struct.new(:name)

        def subject
          @subject ||= RetrySpecification.new(method_name: :test_refund, max_retry_count: 3)
        end

        def test_max_retry_count
          assert_equal 3, subject.max_retry_count
        end

        def test_applies_to_its_test
          refund = Named.new("test_refund")
          applies = subject.applies_to?(refund)

          assert applies
        end

        def test_does_not_apply_to_another_test
          other = Named.new("test_other")
          applies = subject.applies_to?(other)

          refute applies
        end
      end
    end
  end
end
