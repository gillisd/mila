module Mila
  module Minitest
    module Retryable
      # RetrySpecification says how often one test method may be retried.
      #
      # ```
      # specification = Mila::Minitest::Retryable::RetrySpecification.new(method_name: :test_refund, max_retry_count: 3)
      #
      # specification.method_name     # => :test_refund
      # specification.max_retry_count # => 3
      # ```
      #
      RetrySpecification = Data.define(:method_name, :max_retry_count) do
        # Returns whether the specification belongs to the given test.
        #
        # ```
        # specification = RetrySpecification.new(method_name: :test_refund, max_retry_count: 3)
        #
        # specification.applies_to?(CheckoutTest.new("test_refund")) # => true
        # specification.applies_to?(CheckoutTest.new("test_cart"))   # => false
        # ```
        def applies_to?(test)
          test.name == method_name.to_s
        end
      end
    end
  end
end
