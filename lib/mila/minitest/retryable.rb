module Mila
  module Minitest
    ##
    # Lets a test class mark flaky tests to be run again when they fail, by
    # calling +retries+ with an Enumerator above the definition of the test.
    module Retryable
      def self.included(base)
        base.extend ClassMethods
      end

      ##
      # The declarations available to a test class that includes Retryable.
      module ClassMethods
        def retry_specifications
          @retry_specifications ||= []
        end

        ##
        # Retries the next test defined once for every element of +enum+.
        def retries(enum)
          if @pending_retry_specification
            raise ArgumentError, "Cannot define more than one retry specification above a given method"
          end

          @pending_retry_specification = RetrySpecification.new(enum)
        end

        def method_added(method_name)
          super
          return unless @pending_retry_specification

          retry_specifications << @pending_retry_specification.finalize(method_name)
          @pending_retry_specification = nil
        end

        ##
        # The specification that applies to +test+, including inherited ones.
        def find_retry_specification(test)
          ancestors
            .grep(ClassMethods)
            .flat_map(&:retry_specifications)
            .find { it.valid_for_test?(test) }
        end
      end

      def retry_specification
        self.class.find_retry_specification(self)
      end

      def after_teardown
        @retry ||= Retry.new(self)
        @retry.run
        super
      end
    end
  end
end
