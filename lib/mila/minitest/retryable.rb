module Mila
  # Minitest holds additions to Minitest.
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
  # ```
  #
  module Minitest
    # Retryable runs a failing test again before it is reported as failed.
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
    # # CheckoutTest#test_payment_gateway failed: Expected #<Charge:0x...> to be success?. Retrying. Attempt 1 of 3
    # ```
    #
    module Retryable
      def self.included(base) # :nodoc:
        base.extend ClassMethods
      end

      # ClassMethods are the class methods of the test classes that include Retryable.
      #
      # ```
      # class CheckoutTest < Minitest::Test
      #   include Mila::Minitest::Retryable
      # end
      #
      # CheckoutTest.respond_to?(:retry_up_to) # => true
      # ```
      #
      module ClassMethods
        # Returns the retry specifications declared in the test class.
        #
        # ```
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retry_up_to 3
        #   def test_payment_gateway = pass
        # end
        #
        # CheckoutTest.retry_specifications.count                 # => 1
        # CheckoutTest.retry_specifications.first.max_retry_count # => 3
        # ```
        def retry_specifications
          @retry_specifications ||= []
        end

        # Retries the test defined right below it up to `count` times.
        #
        # ```
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retry_up_to 3
        #   def test_payment_gateway
        #     assert_predicate Gateway.charge(20), :success?
        #   end
        #
        #   retry_up_to 2
        #   def test_refund
        #     assert_predicate Gateway.refund(20), :success?
        #   end
        # end
        #
        # CheckoutTest.retry_up_to 0 # => raises ArgumentError: retry_up_to needs a positive Integer, not 0
        #
        # class RefundTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retry_up_to 3
        #   retry_up_to 2
        #   # => raises ArgumentError: Cannot define more than one retry specification above a given method
        # end
        #
        # class GatewayTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retry_up_to 3
        #   def gateway # => raises ArgumentError: retry_up_to must precede a test, not gateway
        #     Gateway.new
        #   end
        # end
        # ```
        def retry_up_to(count)
          if @pending_retry_count
            raise ArgumentError, "Cannot define more than one retry specification above a given method"
          end
          unless count.is_a?(Integer) && count.positive?
            raise ArgumentError, "retry_up_to needs a positive Integer, not #{count.inspect}"
          end

          @pending_retry_count = count
        end

        def method_added(method_name) # :nodoc:
          super
          max_retry_count = @pending_retry_count
          return unless max_retry_count

          @pending_retry_count = nil
          unless method_name.start_with?("test_")
            raise ArgumentError, "retry_up_to must precede a test, not #{method_name}"
          end

          retry_specification = RetrySpecification.new(method_name:, max_retry_count:)
          retry_specifications << retry_specification
        end

        # Returns the retry specification of a test, or `nil` when the test is not retried.
        #
        # ```
        # test = CheckoutTest.new("test_payment_gateway")
        #
        # CheckoutTest.find_retry_specification(test).max_retry_count  # => 3
        # CheckoutTest.find_retry_specification(CheckoutTest.new("x")) # => nil
        #
        # class ExpressCheckoutTest < CheckoutTest; end
        #
        # ExpressCheckoutTest.find_retry_specification(test).max_retry_count # => 3
        # ```
        def find_retry_specification(test)
          classes = ancestors.grep(ClassMethods)
          classes.each { it.send(:reject_dangling_retries) }
          classes.flat_map(&:retry_specifications).find { it.applies_to?(test) }
        end

        private

        def reject_dangling_retries
          return unless @pending_retry_count

          raise ArgumentError, "retry_up_to must precede a test, but #{self} ends with one that precedes nothing"
        end
      end

      # Returns the retry specification of the test, or `nil` when it is not retried.
      #
      # ```
      # CheckoutTest.new("test_payment_gateway").retry_specification.max_retry_count # => 3
      # CheckoutTest.new("test_cart").retry_specification                            # => nil
      # ```
      def retry_specification
        self.class.find_retry_specification(self)
      end

      def before_setup # :nodoc:
        (@retry ||= Retry.new(self)).checkpoint
        super
      end

      def after_teardown # :nodoc:
        (@retry ||= Retry.new(self)).run
        super
      end
    end
  end
end
