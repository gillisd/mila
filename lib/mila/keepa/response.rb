module Mila
  module Keepa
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

      def asin
        product.asin
      end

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
