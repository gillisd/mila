module Mila
  module Minitest
    module Retryable
      # RetrySpecification says how often one test method may be retried.
      #
      # ```
      # specification = Mila::Minitest::Retryable::RetrySpecification.new(3.times)
      # specification.pending? # => true
      #
      # specification.finalize(:test_payment_gateway)
      # specification.pending?        # => false
      # specification.max_retry_count # => 3
      # ```
      #
      class RetrySpecification
        # Returns a specification with one retry for every element of `enum`.
        #
        # ```
        # RetrySpecification = Mila::Minitest::Retryable::RetrySpecification
        #
        # RetrySpecification.new(3.times).max_retry_count                     # => 3
        # RetrySpecification.new(2.times, method_name: :test_refund).pending? # => false
        # ```
        def initialize(enum, method_name: nil)
          @enum = enum
          @method_name = method_name
        end

        # Returns whether the specification still waits for its test method.
        #
        # ```
        # specification = RetrySpecification.new(3.times)
        # specification.pending? # => true
        #
        # specification.finalize(:test_refund)
        # specification.pending? # => false
        # ```
        def pending?
          @method_name.nil?
        end

        # Returns whether the specification belongs to the given test.
        #
        # ```
        # specification = RetrySpecification.new(3.times, method_name: :test_refund)
        #
        # specification.valid_for_test?(CheckoutTest.new("test_refund")) # => true
        # specification.valid_for_test?(CheckoutTest.new("test_cart"))   # => false
        # ```
        def valid_for_test?(test)
          test.name == @method_name.to_s
        end

        # Raises an `ArgumentError` unless the specification is valid.
        #
        # ```
        # RetrySpecification.new(3.times, method_name: :test_refund).validate! # => nil
        # RetrySpecification.new(3, method_name: :test_refund).validate!       # => raises ArgumentError
        # ```
        def validate!
          return if valid?

          raise ArgumentError, "Invalid retry specification: #{@enum.inspect}"
        end

        # Returns whether the specification has an Enumerator and a test method.
        #
        # ```
        # RetrySpecification.new(3.times, method_name: :test_refund).valid? # => true
        # RetrySpecification.new(3, method_name: :test_refund).valid?       # => false
        # RetrySpecification.new(3.times).valid?                            # => false
        # ```
        def valid?
          [@enum, @method_name] in [Enumerator, Symbol]
        end

        # Assigns the test method and returns the specification.
        #
        # ```
        # specification = RetrySpecification.new(3.times).finalize(:test_refund)
        # specification.pending? # => false
        #
        # RetrySpecification.new(3).finalize(:test_refund) # => raises ArgumentError
        # ```
        def finalize(method_name)
          @method_name = method_name
          validate!
          self
        end

        # Returns how often the test may be retried.
        #
        # ```
        # RetrySpecification.new(3.times).max_retry_count     # => 3
        # RetrySpecification.new([1, 2].each).max_retry_count # => 2
        # ```
        def max_retry_count
          @enum.count
        end
      end
    end
  end
end
