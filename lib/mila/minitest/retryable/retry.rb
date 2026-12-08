module Mila
  module Minitest
    module Retryable
      # Retry runs a failed test again until it passes or its retries are used up.
      #
      # ```
      # retry_of_test = Mila::Minitest::Retryable::Retry.new(failed_test)
      #
      # retry_of_test.due? # => true
      # retry_of_test.run
      # # CheckoutTest#test_payment_gateway failed. Retrying. Attempt 1 of 3
      # failed_test.passed? # => true
      # ```
      #
      class Retry
        # Returns the retry of a test that includes Retryable.
        #
        # ```
        # Mila::Minitest::Retryable::Retry.new(CheckoutTest.new("test_payment_gateway"))
        # ```
        def initialize(test)
          @test = test
          @running = false
          @checkpoint = nil
        end

        # Remembers the state of the test before it first runs, so that every retry starts from it.
        #
        # ```
        # test = CheckoutTest.new("test_payment_gateway")
        # retry_of_test = Mila::Minitest::Retryable::Retry.new(test)
        #
        # retry_of_test.checkpoint
        # test.instance_variable_set(:@gateway, Gateway.new)
        # test.failures << failure
        #
        # retry_of_test.run
        # # CheckoutTest#test_payment_gateway failed. Retrying. Attempt 1 of 3
        # test.instance_variable_defined?(:@gateway) # => false
        # ```
        def checkpoint
          @checkpoint ||= @test.instance_variables
        end

        # Runs the test again when it is due.
        #
        # ```
        # retry_of_test = Mila::Minitest::Retryable::Retry.new(failed_test)
        #
        # retry_of_test.run
        # # CheckoutTest#test_payment_gateway failed. Retrying. Attempt 1 of 3
        # # CheckoutTest#test_payment_gateway failed. Retrying. Attempt 2 of 3
        # failed_test.passed? # => true
        #
        # Mila::Minitest::Retryable::Retry.new(never_passing_test).run
        # never_passing_test.failures.count         # => 1
        # never_passing_test.failures.first.message # => "first run 1"
        # ```
        def run
          return unless due?

          first_run = [@test.failures.dup, @test.assertions]
          rerun
          @test.failures, @test.assertions = first_run unless @test.passed?
        end

        # Returns whether the test failed and has a retry specification.
        #
        # ```
        # Mila::Minitest::Retryable::Retry.new(failed_test).due? # => true
        # Mila::Minitest::Retryable::Retry.new(passed_test).due? # => false
        # ```
        def due?
          return false if @running || @test.passed? || @test.skipped?

          !@test.retry_specification.nil?
        end

        private

        def rerun
          @running = true
          1.upto(max_attempts) do
            attempt(it)
            break if @test.passed?
          end
        ensure
          @running = false
        end

        def attempt(number)
          puts "#{@test.class}##{@test.name} failed. Retrying. Attempt #{number} of #{max_attempts}"
          @test.failures.clear
          @test.assertions = 0
          restore
          @test.run
        end

        def restore
          return unless @checkpoint

          (@test.instance_variables - @checkpoint).each { @test.remove_instance_variable(it) }
        end

        def max_attempts
          @test.retry_specification.max_retry_count
        end
      end
    end
  end
end
