module Mila
  module Keepa
    # Response is what Keepa answers to a product request.
    #
    # ```
    # response = Mila::Keepa::Response.parse(json)
    #
    # response.asin            # => "B0GSJ5HZCR"
    # response.product.title   # => "Widget"
    # response.tokens_left     # => 299
    # response.tokens_consumed # => 1
    # ```
    #
    class Response < Data.define(
      :processing_time_in_ms,
      :products,
      :refill_in,
      :refill_rate,
      :timestamp,
      :token_flow_reduction,
      :tokens_consumed,
      :tokens_left,
    )
      using Refinements::String

      # Builds a response from the JSON string Keepa sends.
      #
      # ```
      # json = '{"timestamp":1796558400000,"tokensLeft":299,"refillIn":1000,"refillRate":5,' \
      #        '"tokenFlowReduction":0.0,"tokensConsumed":1,"processingTimeInMs":12,' \
      #        '"products":[{"asin":"B0GSJ5HZCR","title":"Widget"}]}'
      #
      # response = Mila::Keepa::Response.parse(json)
      # response.tokens_left    # => 299
      # response.products.count # => 1
      #
      # Mila::Keepa::Response.parse("{}") # => raises ArgumentError
      # Mila::Keepa::Response.parse(nil)  # => raises ArgumentError
      # ```
      def self.parse(string)
        raise ArgumentError, "#{string.inspect} must be a string" unless string.is_a?(String)

        case Flexor[string]
        in { payload: Flexor => payload }
        in { products: Array } => payload
        else
          raise ArgumentError, "Failed to parse string: #{string[0..100]}"
        end
        build payload
      end

      def self.build(payload)
        payload
          .then { |pay|
            pay
              .keys
              .inject({}) { |h, k| h.merge(k => pay.public_send(k)) }
              .transform_keys(&:to_s)
              .transform_keys(&:underscore)
              .transform_keys(&:to_sym)
              .then { new(**it) }
          }
      end

      private_class_method :build

      # Returns the ASIN of the product.
      #
      # ```
      # response.asin # => "B0GSJ5HZCR"
      # ```
      def asin
        product.asin
      end

      # Returns the only product of the response.
      #
      # ```
      # response.product.asin  # => "B0GSJ5HZCR"
      # response.product.title # => "Widget"
      # response.product.csv   # => [[8373840, 1999], nil, nil, nil]
      #
      # response_with_two_products.product # => raises RuntimeError: Expected only one product but found 2
      # ```
      def product
        case products
        in [prod]
        else
          raise "Expected only one product but found #{products.count}"
        end
        prod
      end
    end
  end
end
