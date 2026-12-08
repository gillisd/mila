module Mila
  # Minitest holds additions to Minitest.
  #
  # ```
  # class CheckoutTest < Minitest::Test
  #   include Mila::Minitest::Retryable
  #
  #   retries 3.times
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
    #   retries 3.times
    #   def test_payment_gateway
    #     assert_predicate Gateway.charge(20), :success?
    #   end
    # end
    # # CheckoutTest#test_payment_gateway failed. Retrying. Attempt 1 of 3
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
      # CheckoutTest.respond_to?(:retries) # => true
      # ```
      #
      module ClassMethods
        # Returns the retry specifications declared in the test class.
        #
        # ```
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retries 3.times
        #   def test_payment_gateway = pass
        # end
        #
        # CheckoutTest.retry_specifications.count                 # => 1
        # CheckoutTest.retry_specifications.first.max_retry_count # => 3
        # ```
        def retry_specifications
          @retry_specifications ||= []
        end

        # Retries the test defined right below it once for every element of `enum`.
        #
        # ```
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retries 3.times
        #   def test_payment_gateway
        #     assert_predicate Gateway.charge(20), :success?
        #   end
        #
        #   retries [1, 2].each
        #   def test_refund
        #     assert_predicate Gateway.refund(20), :success?
        #   end
        # end
        #
        # class CheckoutTest < Minitest::Test
        #   include Mila::Minitest::Retryable
        #
        #   retries 3       # => raises ArgumentError: Invalid retry specification: 3
        #
        #   retries 3.times
        #   retries 2.times # => raises ArgumentError
        #
        #   retries 3.times
        #   def gateway     # => raises ArgumentError: retries must precede a test, not gateway
        #     Gateway.new
        #   end
        # end
        # ```
        def retries(enum)
          if @pending_retry_specification
            raise ArgumentError, "Cannot define more than one retry specification above a given method"
          end

          raise ArgumentError, "Invalid retry specification: #{enum.inspect}" unless enum.is_a?(Enumerator)

          @pending_retry_specification = RetrySpecification.new(enum)
        end

        def method_added(method_name) # :nodoc:
          super
          specification = @pending_retry_specification
          return unless specification

          @pending_retry_specification = nil
          raise ArgumentError, "retries must precede a test, not #{method_name}" unless method_name.start_with?("test_")

          retry_specifications << specification.finalize(method_name)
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
          ancestors
            .grep(ClassMethods)
            .flat_map(&:retry_specifications)
            .find { it.valid_for_test?(test) }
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
