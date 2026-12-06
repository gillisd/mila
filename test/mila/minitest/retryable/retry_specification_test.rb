require_relative "../../../test_helper"

module Mila
  module Minitest
    module Retryable
      class RetrySpecificationTest < ::Minitest::Test
        Named = Struct.new(:name)

        def subject
          @subject ||= RetrySpecification.new(3.times)
        end

        def test_pending
          assert_predicate subject, :pending?
        end

        def test_pending_after_finalize
          refute_predicate subject.finalize(:test_it), :pending?
        end

        def test_pending_with_method_name
          refute_predicate RetrySpecification.new(3.times, method_name: :test_it), :pending?
        end

        def test_finalize_returns_the_specification
          assert_same subject, subject.finalize(:test_it)
        end

        def test_finalize_rejects_non_enumerators
          assert_raises(ArgumentError) { RetrySpecification.new(3).finalize(:test_it) }
        end

        def test_valid
          assert_predicate subject.finalize(:test_it), :valid?
        end

        def test_valid_while_pending
          refute_predicate subject, :valid?
        end

        def test_valid_with_non_enumerator
          refute_predicate RetrySpecification.new(3, method_name: :test_it), :valid?
        end

        def test_validate
          assert_nil subject.finalize(:test_it).validate!
        end

        def test_validate_while_pending
          assert_raises(ArgumentError) { subject.validate! }
        end

        def test_valid_for_test
          assert subject.finalize(:test_it).valid_for_test?(Named.new("test_it"))
        end

        def test_valid_for_other_test
          refute subject.finalize(:test_it).valid_for_test?(Named.new("test_other"))
        end

        def test_max_retry_count
          assert_equal 3, subject.max_retry_count
        end
      end
    end
  end
end
