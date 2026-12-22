module Mila
  module Minitest
    module Retryable
      # Retry runs a failed test again until it passes or its retries are used up.
      #
      # ```
      # class CheckoutTest < Minitest::Test
      #   include Mila::Minitest::Retryable
      #
      #   retry_up_to 3
      #   def test_payment_gateway
      #     assert_predicate Gateway.charge(20), :success?
      #   end
      # end
      #
      # result = CheckoutTest.new("test_payment_gateway").run
      # # CheckoutTest#test_payment_gateway failed: Expected #<Charge:0x...> to be success?. Retrying. Attempt 1 of 3
      # result.passed? # => true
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

        # Remembers which instance variables the test has before it first runs. Every retry removes the
        # instance variables set since.
        #
        # ```
        # test = CheckoutTest.new("test_payment_gateway")
        # retry_of_test = Mila::Minitest::Retryable::Retry.new(test)
        #
        # retry_of_test.checkpoint # => [:@NAME, :@failures, :@assertions]
        # ```
        def checkpoint
          @checkpoint ||= @test.instance_variables
        end

        # Runs the test again when it is due.
        #
        # ```
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   class << self
        #     attr_accessor :runs
        #   end
        #   self.runs = 0
        #
        #   retry_up_to 3
        #   def test_payment_gateway
        #     assert_predicate Gateway.charge(20), :success?
        #   end
        #
        #   retry_up_to 2
        #   def test_refund
        #     flunk "run #{self.class.runs += 1}"
        #   end
        # end
        #
        # result = CheckoutTest.new("test_payment_gateway").run
        # # CheckoutTest#test_payment_gateway failed: Expected #<Charge:0x...> to be success?. Retrying. Attempt 1 of 3
        # # CheckoutTest#test_payment_gateway failed: Expected #<Charge:0x...> to be success?. Retrying. Attempt 2 of 3
        # result.passed? # => true
        #
        # result = CheckoutTest.new("test_refund").run
        # # CheckoutTest#test_refund failed: run 1. Retrying. Attempt 1 of 2
        # # CheckoutTest#test_refund failed: run 2. Retrying. Attempt 2 of 2
        # result.failures.map(&:message) # => ["run 1"]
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
          begin
            @running = true
            1.upto(max_retry_count) do
              attempt(it)
              break if @test.passed?
            end
          ensure
            @running = false
          end
        end

        def attempt(number)
          puts "#{@test.class}##{@test.name} failed: #{@test.failures.first.message.delete_suffix(".")}. " \
               "Retrying. Attempt #{number} of #{max_retry_count}"
          @test.failures.clear
          @test.assertions = 0
          restore
          @test.run
        end

        def restore
          return unless @checkpoint

          (@test.instance_variables - @checkpoint).each { @test.remove_instance_variable(it) }
        end

        def max_retry_count
          @test.retry_specification.max_retry_count
        end
      end
    end
  end
end
