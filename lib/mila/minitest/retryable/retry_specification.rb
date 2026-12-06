module Mila
  module Minitest
    module Retryable
      ##
      # How often a single test method may be retried. A specification is
      # pending until the test method defined after it is known.
      class RetrySpecification
        def initialize(enum, method_name: nil)
          @enum = enum
          @method_name = method_name
        end

        def pending?
          @method_name.nil?
        end

        def valid_for_test?(test)
          test.name == @method_name.to_s
        end

        def validate!
          return if valid?

          raise ArgumentError, "Invalid retry specification: #{@enum.inspect}"
        end

        def valid?
          [@enum, @method_name] in [Enumerator, Symbol]
        end

        ##
        # Binds the specification to the test method named +method_name+.
        def finalize(method_name)
          @method_name = method_name
          validate!
          self
        end

        def max_retry_count
          @enum.count
        end
      end
    end
  end
end
