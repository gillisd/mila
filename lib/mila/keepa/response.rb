require "flexor"
require "json"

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
    # response.timestamp_ms    # => 1796558400000
    # ```
    #
    class Response < Data.define(
      :processing_time_in_ms,
      :products,
      :refill_in,
      :refill_rate,
      :timestamp_ms,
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
      # Mila::Keepa::Response.parse('{"products":[]}').tokens_left     # => nil
      # Mila::Keepa::Response.parse('{"products":[],"newKey":1}').to_h # => {processing_time_in_ms: nil, ...}
      #
      # Mila::Keepa::Response.parse('{"error":{"message":"Unknown ASIN"}}') # => raises Mila::Keepa::Error: Unknown ASIN
      # Mila::Keepa::Response.parse("{}")       # => raises Mila::Keepa::Error: Keepa answered without products: {}
      # Mila::Keepa::Response.parse("not json") # => raises Mila::Keepa::Error: Keepa answered with invalid JSON
      # Mila::Keepa::Response.parse(nil)                                    # => raises ArgumentError
      # ```
      def self.parse(string)
        raise ArgumentError, "#{string.inspect} must be a string" unless string.is_a?(String)

        case extract_payload(string)
        in { error: } if error
          description = describe_error(error, answer: string)
          raise ReportedError, description
        in { products: Array => products } => payload if products.all?(Flexor) then build payload
        in { products: Array => products }
          raise Error, "Keepa answered with a product that is not an object: #{products.grep_v(Flexor).first.inspect}"
        else raise Error, "Keepa answered without products: #{string[0, 100]}"
        end
      end

      def self.extract_payload(string)
        case parse_answer(string)
        in { payload: Flexor => payload } then payload
        in answer then answer
        end
      end

      def self.parse_answer(string)
        begin
          Flexor[string]
        rescue ::JSON::ParserError
          raise Error, "Keepa answered with invalid JSON: #{string[0, 100]}"
        rescue ArgumentError
          raise Error, "Keepa answered with JSON that is not an object: #{string[0, 100]}"
        end
      end

      def self.build(payload)
        fields = payload.keys.to_h { [it.to_s.underscore.to_sym, payload.public_send(it)] }
        timestamp = fields.delete(:timestamp)
        fields[:timestamp_ms] = timestamp
        new(**members.to_h { [it, fields[it]] })
      end

      def self.describe_error(error, answer:)
        text = case error
               in { message: String => message } then message
               in String then error
               else ""
               end
        text.empty? ? "Keepa answered with an error: #{answer[0, 100]}" : text
      end

      private_class_method :extract_payload, :parse_answer, :build, :describe_error

      def initialize(products:, **)
        unless products.is_a?(Array) && products.all?(Flexor)
          raise ArgumentError, "products must be an Array of Keepa products, not #{products.inspect}"
        end

        super
      end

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
      # response_with_two_products.product # => raises Mila::Keepa::Error: Expected only one product but found 2
      # ```
      def product
        case products
        in [prod]
        else
          raise Error, "Expected only one product but found #{products.count}"
        end
        prod
      end
    end
  end
end
