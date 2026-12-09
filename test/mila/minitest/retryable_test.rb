require_relative "../../test_helper"

module Mila
  module Minitest
    class RetryableTest < ::Minitest::Test
      include Support::Rescue

      RETRY_LOG = /Flaky#test_once failed: boom\. Retrying\. Attempt 1 of 2/

      class Flaky < ::Minitest::Test
        include Retryable

        singleton_class.attr_accessor :attempts

        def setup
          self.class.attempts = self.class.attempts.to_i + 1
        end

        retry_up_to 3
        def test_passes_on_second_attempt
          assert_equal 2, self.class.attempts
        end

        retry_up_to 2
        def test_never_passes
          flunk "attempt #{self.class.attempts}"
        end

        retry_up_to 2
        def test_raises
          raise "boom"
        end

        retry_up_to 2
        def test_passes
          pass
        end

        retry_up_to 2
        def test_skips
          skip "never retried"
        end

        def test_fails_without_retries
          flunk
        end

        retry_up_to 2
        def test_once
          flunk "boom" if self.class.attempts == 1
        end

        def first_attempt_seen
          @first_attempt_seen ||= self.class.attempts
        end

        retry_up_to 2
        def test_passes_with_fresh_state
          assert_equal 2, first_attempt_seen
        end
      end

      class Inherited < Flaky
      end

      def self.build_test_class_from(parent)
        Class.new(parent).tap { ::Minitest::Runnable.runnables.delete(it) }
      end

      def self.build_test_class(&)
        Class.new(::Minitest::Test, &).tap { ::Minitest::Runnable.runnables.delete(it) }
      end

      [Flaky, Inherited].each { ::Minitest::Runnable.runnables.delete(it) }

      def retryable_class
        self.class.build_test_class { include Retryable }
      end

      def run_test(name, klass: Flaky)
        klass.attempts = 0
        result = nil
        out, = capture_io { result = klass.new(name).run }
        [result, out]
      end

      def test_passing_retry_passes_the_test
        result, = run_test("test_passes_on_second_attempt")

        assert_predicate result, :passed?
      end

      def test_retry_starts_from_fresh_state
        result, = run_test("test_passes_with_fresh_state")

        assert_predicate result, :passed?
      end

      def test_passing_retry_stops_retrying
        run_test("test_passes_on_second_attempt")

        assert_equal 2, Flaky.attempts
      end

      def test_passing_retry_keeps_its_assertions
        result, = run_test("test_passes_on_second_attempt")

        assert_equal 1, result.assertions
      end

      def test_retry_is_announced
        _, out = run_test("test_passes_on_second_attempt")

        assert_includes out, "test_passes_on_second_attempt failed: Expected: 2\n  Actual: 1. Retrying. Attempt 1 of 3"
      end

      def test_failing_retries_fail_the_test
        result, = run_test("test_never_passes")

        refute_predicate result, :passed?
      end

      def test_failing_retries_use_every_attempt
        run_test("test_never_passes")

        assert_equal 3, Flaky.attempts
      end

      def test_failing_retries_keep_the_first_failure
        result, = run_test("test_never_passes")

        assert_equal ["attempt 1"], result.failures.map(&:message)
      end

      def test_errors_are_retried
        run_test("test_raises")

        assert_equal 3, Flaky.attempts
      end

      def test_passing_test_is_not_retried
        run_test("test_passes")

        assert_equal 1, Flaky.attempts
      end

      def test_skipped_test_is_not_retried
        run_test("test_skips")

        assert_equal 1, Flaky.attempts
      end

      def test_test_without_retries_is_not_retried
        run_test("test_fails_without_retries")

        assert_equal 1, Flaky.attempts
      end

      def test_retries_are_inherited
        run_test("test_never_passes", klass: Inherited)

        assert_equal 3, Inherited.attempts
      end

      def test_retry_specification
        assert_equal 3, Flaky.new("test_passes_on_second_attempt").retry_specification.max_retry_count
      end

      def test_retry_specification_without_retries
        assert_nil Flaky.new("test_fails_without_retries").retry_specification
      end

      def test_self_retry_specifications
        assert_equal 7, Flaky.retry_specifications.size
      end

      def test_self_retry_specifications_are_per_class
        assert_empty Inherited.retry_specifications
      end

      def test_self_retries_rejects_two_specifications_for_one_test
        declaration = lambda do
          self.class.build_test_class do
            include Retryable

            retry_up_to 2
            retry_up_to 3
          end
        end

        assert_equal "Cannot define more than one retry specification above a given method",
                     error_from(&declaration).message
      end

      def test_self_retries_rejects_a_dangling_specification
        klass = retryable_class
        klass.retry_up_to 3

        assert_equal "retry_up_to must precede a test, but #{klass} ends with one that precedes nothing",
                     error_from { klass.find_retry_specification(klass.new("test_x")) }.message
      end

      def test_self_retries_rejects_a_method_that_is_not_a_test
        declaration = lambda do
          self.class.build_test_class do
            include Retryable

            retry_up_to 2
            define_method(:helper) { 1 }
          end
        end

        assert_equal "retry_up_to must precede a test, not helper", error_from(&declaration).message
      end

      def test_a_trailing_retries_of_a_parent_fails_its_subclass
        parent = retryable_class
        parent.retry_up_to 2
        child = self.class.build_test_class_from(parent)

        assert_equal "retry_up_to must precede a test, but #{parent} ends with one that precedes nothing",
                     error_from { child.new("test_x").retry_specification }.message
      end

      def test_retry_up_to_names_a_count_that_is_not_an_integer
        assert_equal "retry_up_to needs a positive Integer, not #{3.times.inspect}",
                     error_from { retryable_class.retry_up_to 3.times }.message
      end

      def test_retry_up_to_rejects_zero
        assert_equal "retry_up_to needs a positive Integer, not 0", error_from { retryable_class.retry_up_to 0 }.message
      end

      def test_a_trailing_retries_fails_the_first_test_that_looks_it_up
        klass = retryable_class
        klass.retry_up_to 2

        assert_equal "retry_up_to must precede a test, but #{klass} ends with one that precedes nothing",
                     error_from { klass.new("test_x").retry_specification }.message
      end

      def test_retry_log_names_the_failure
        assert_output(RETRY_LOG) do
          Flaky.attempts = 0
          Flaky.new("test_once").run
        end
      end
    end
  end
end
