module Mila
  module Minitest
    module Retryable
      ##
      # The second chance a failed test gets. The test is run again until it
      # passes. A test that uses up the attempts of its specification keeps
      # the failures of its first run.
      class Retry
        def initialize(test)
          @test = test
          @running = false
        end

        def run
          return unless due?

          first_run = [@test.failures.dup, @test.assertions]
          rerun
          @test.failures, @test.assertions = first_run unless @test.passed?
        end

        ##
        # Whether the test failed and may be run again. A test is never
        # retried from within one of its own retries.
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
          @test.run
        end

        def max_attempts
          @test.retry_specification.max_retry_count
        end
      end
    end
  end
end
