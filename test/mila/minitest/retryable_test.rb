require_relative "../../test_helper"

module Mila
  module Minitest
    class RetryableTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      Run = Data.define(:result, :output, :attempts)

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
        fresh = klass.clone
        result = nil
        output, = capture_io { result = fresh.new(name).run }
        Run.new(result:, output:, attempts: fresh.attempts)
      end

      def count_attempts(name, klass: Flaky)
        run_test(name, klass:).attempts
      end

      def test_passing_retry_passes_the_test
        result = run_test("test_passes_on_second_attempt").result

        assert_predicate result, :passed?
      end

      def test_retry_starts_from_fresh_state
        result = run_test("test_passes_with_fresh_state").result

        assert_predicate result, :passed?
      end

      def test_passing_retry_stops_retrying
        attempts = count_attempts("test_passes_on_second_attempt")

        assert_equal 2, attempts
      end

      def test_passing_retry_keeps_its_assertions
        result = run_test("test_passes_on_second_attempt").result

        assert_equal 1, result.assertions
      end

      def test_retry_is_announced
        output = run_test("test_passes_on_second_attempt").output

        assert_includes output,
                        "test_passes_on_second_attempt failed: Expected: 2\n  Actual: 1. Retrying. Attempt 1 of 3"
      end

      def test_failing_retries_fail_the_test
        result = run_test("test_never_passes").result

        refute_predicate result, :passed?
      end

      def test_failing_retries_use_every_attempt
        attempts = count_attempts("test_never_passes")

        assert_equal 3, attempts
      end

      def test_failing_retries_keep_the_first_failure
        result = run_test("test_never_passes").result
        failure_messages = result.failures.map(&:message)

        assert_equal ["attempt 1"], failure_messages
      end

      def test_errors_are_retried
        attempts = count_attempts("test_raises")

        assert_equal 3, attempts
      end

      def test_passing_test_is_not_retried
        attempts = count_attempts("test_passes")

        assert_equal 1, attempts
      end

      def test_skipped_test_is_not_retried
        attempts = count_attempts("test_skips")

        assert_equal 1, attempts
      end

      def test_test_without_retries_is_not_retried
        attempts = count_attempts("test_fails_without_retries")

        assert_equal 1, attempts
      end

      def test_retries_are_inherited
        attempts = count_attempts("test_never_passes", klass: Inherited)

        assert_equal 3, attempts
      end

      def test_retry_specification
        test = Flaky.new("test_passes_on_second_attempt")

        assert_equal 3, test.retry_specification.max_retry_count
      end

      def test_retry_specification_without_retries
        test = Flaky.new("test_fails_without_retries")

        assert_nil test.retry_specification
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
        error = error_from(&declaration)

        assert_equal "Cannot define more than one retry specification above a given method", error.message
      end

      def test_self_retries_rejects_a_dangling_specification
        klass = retryable_class
        klass.retry_up_to 3
        test = klass.new("test_x")

        assert_equal "retry_up_to must precede a test, but #{klass} ends with one that precedes nothing",
                     error_from { klass.find_retry_specification(test) }.message
      end

      def test_self_retries_rejects_a_method_that_is_not_a_test
        declaration = lambda do
          self.class.build_test_class do
            include Retryable

            retry_up_to 2
            define_method(:helper) { 1 }
          end
        end
        error = error_from(&declaration)

        assert_equal "retry_up_to must precede a test, not helper", error.message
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
    end
  end
end
