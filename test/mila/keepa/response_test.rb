require_relative "../../test_helper"

module Mila
  module Keepa
    class ResponseTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def subject
        @subject ||= begin
          fixture = load_fixture("keepacache.json", format: :string)
          Response.parse(fixture)
        end
      end

      def test_self_parse_cache_json
        assert_equal 53_590, subject.tokens_left
      end

      def test_self_parse_payload_json
        load_fixture("keepacache.json", format: :json) => { payload: }
        response = Response.parse(payload.to_json)

        assert_equal 53_590, response.tokens_left
      end

      def test_self_parse_reads_the_timestamp_in_milliseconds
        response = Response.parse('{"timestamp":1796558400000,"products":[]}')

        assert_equal 1_796_558_400_000, response.timestamp_ms
      end

      def test_self_parse_underscores_the_keys
        assert_equal 804, subject.processing_time_in_ms
      end

      def test_self_parse_rejects_non_strings
        error = error_from { Response.parse({ products: [] }) }

        assert_match(/must be a string/, error.message)
      end

      def test_self_parse_raises_keepa_error_without_products
        assert_equal "Keepa answered without products: {\"tokensLeft\":0}",
                     error_from { Response.parse('{"tokensLeft":0}') }.message
      end

      def test_self_parse_raises_keepa_error_for_invalid_json
        assert_kind_of(Mila::Keepa::Error, error_from { Response.parse("not json") })
      end

      def test_self_parse_names_the_invalid_json
        assert_equal "Keepa answered with invalid JSON: not json", error_from { Response.parse("not json") }.message
      end

      def test_self_parse_raises_keepa_error_for_json_that_is_not_an_object
        assert_kind_of(Mila::Keepa::Error, error_from { Response.parse("[1]") })
      end

      def test_self_parse_names_json_that_is_not_an_object
        assert_equal "Keepa answered with JSON that is not an object: null",
                     error_from { Response.parse("null") }.message
      end

      def test_self_parse_names_an_error_without_a_message
        assert_equal 'Keepa answered with an error: {"error":{"message":null}}',
                     error_from { Response.parse('{"error":{"message":null}}') }.message
      end

      def test_self_parse_names_an_empty_error
        assert_equal 'Keepa answered with an error: {"error":""}', error_from { Response.parse('{"error":""}') }.message
      end

      def test_self_parse_names_a_product_that_is_not_an_object
        assert_equal 'Keepa answered with a product that is not an object: "x"',
                     error_from { Response.parse('{"products":["x"]}') }.message
      end

      def test_products_must_be_a_list
        assert_kind_of(ArgumentError, error_from { subject.with(products: nil) })
      end

      def test_self_parse_ignores_a_null_error
        response = Response.parse('{"error":null,"products":[]}')

        assert_equal [], response.products
      end

      def test_self_parse_raises_the_error_keepa_sends
        json = '{"tokensLeft": 3, "error": {"type": "invalidParameter", "message": "Unknown ASIN"}}'

        assert_equal "Unknown ASIN", error_from { Response.parse(json) }.message
      end

      def test_self_parse_raises_a_keepa_error_for_an_error_payload
        assert_raises(Keepa::Error) { Response.parse('{"error": "nope"}') }
      end

      def test_self_parse_raises_a_reported_error_for_an_error_payload
        assert_kind_of(Keepa::ReportedError, error_from { Response.parse('{"error": "nope"}') })
      end

      def test_self_parse_raises_a_plain_error_text
        assert_equal "nope", error_from { Response.parse('{"error": "nope"}') }.message
      end

      def test_self_parse_ignores_unknown_keys
        response = Response.parse('{"products": [], "tokensLeft": 3, "brandNewKey": 1}')

        assert_equal 3, response.tokens_left
      end

      def test_self_parse_leaves_missing_keys_nil
        response = Response.parse('{"products": []}')

        assert_nil response.tokens_left
      end

      def test_error_is_a_mila_error
        assert_operator Keepa::Error, :<, Mila::Error
      end

      def test_product_picks_only_product
        assert_equal "B0GSJ5HZCR", subject.product.asin
      end

      def test_product_rejects_many_products
        response = subject.with(products: subject.products * 2)

        assert_equal "Expected only one product but found 2", error_from { response.product }.message
      end

      def test_product_rejects_no_products
        assert_equal "Expected only one product but found 0", error_from { subject.with(products: []).product }.message
      end

      def test_asin
        assert_equal "B0GSJ5HZCR", subject.asin
      end
    end
  end
end
