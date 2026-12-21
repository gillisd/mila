require_relative "../../../test_helper"

module Mila
  module Minitest
    module Retryable
      class RetryTest < ::Minitest::Test
        class Flaky
          attr_accessor :failures, :assertions
          attr_reader :runs, :name

          def initialize(passes_on:, max_retry_count: 2)
            @passes_on = passes_on
            @max_retry_count = max_retry_count
            @runs = 1
            @name = "test_flaky"
            @failures = [::Minitest::Assertion.new("first failure")]
            @assertions = 4
          end

          def run
            @runs += 1
            @assertions = 1
            @failures << ::Minitest::Assertion.new("failure #{@runs}") unless @runs >= @passes_on
          end

          def passed?
            failures.empty?
          end

          def skipped?
            false
          end

          def retry_specification
            RetrySpecification.new(method_name: :test_flaky, max_retry_count: @max_retry_count) if @max_retry_count
          end
        end

        def retry_test(test)
          capture_io { Retry.new(test).run }
          test
        end

        def test_run_reruns_until_the_test_passes
          assert_equal 2, retry_test(Flaky.new(passes_on: 2)).runs
        end

        def test_run_clears_the_failures_of_a_passing_test
          assert_empty retry_test(Flaky.new(passes_on: 2)).failures
        end

        def test_run_keeps_the_assertions_of_the_passing_attempt
          assert_equal 1, retry_test(Flaky.new(passes_on: 2)).assertions
        end

        def test_run_stops_at_the_maximum
          assert_equal 3, retry_test(Flaky.new(passes_on: 9)).runs
        end

        def test_run_restores_the_first_failures
          assert_equal ["first failure"], retry_test(Flaky.new(passes_on: 9)).failures.map(&:message)
        end

        def test_run_restores_the_first_assertions
          assert_equal 4, retry_test(Flaky.new(passes_on: 9)).assertions
        end

        def test_run_without_specification
          assert_equal 1, retry_test(Flaky.new(passes_on: 2, max_retry_count: nil)).runs
        end

        def test_run_announces_every_attempt
          out, = capture_io { Retry.new(Flaky.new(passes_on: 9)).run }

          assert_includes out, "#test_flaky failed: failure 2. Retrying. Attempt 2 of 2"
        end

        def test_run_announces_a_message_ending_in_a_period_with_one_period
          test = Flaky.new(passes_on: 9)
          test.failures = [::Minitest::Assertion.new("Expected 1 to be success?.")]
          out, = capture_io { Retry.new(test).run }

          assert_includes out, "failed: Expected 1 to be success?. Retrying. Attempt 1 of 2"
        end

        def test_due
          test = Flaky.new(passes_on: 2)

          assert_predicate Retry.new(test), :due?
        end

        def test_due_for_passed_test
          test = Flaky.new(passes_on: 2)
          test.failures = []

          refute_predicate Retry.new(test), :due?
        end

        def test_due_for_skipped_test
          test = Flaky.new(passes_on: 2)
          due = test.stub(:skipped?, true) { Retry.new(test).due? }

          refute due
        end

        def test_due_without_specification
          test = Flaky.new(passes_on: 2, max_retry_count: nil)

          refute_predicate Retry.new(test), :due?
        end
      end
    end
  end
end
