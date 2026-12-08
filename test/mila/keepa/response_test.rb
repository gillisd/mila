require_relative "../../test_helper"

module Mila
  module Keepa
    class ResponseTest < ::Minitest::Test
      include Support::Fixtures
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
        load_fixture("keepacache.json", format: :hash) => { payload: }
        response = Response.parse(payload.to_json)

        assert_equal 53_590, response.tokens_left
      end

      def test_self_parse_underscores_the_keys
        assert_kind_of Integer, subject.processing_time_in_ms
      end

      def test_self_parse_rejects_non_strings
        error = error_from { Response.parse({ products: [] }) }

        assert_match(/must be a string/, error.message)
      end

      def test_self_parse_rejects_json_without_products
        assert_raises(ArgumentError) { Response.parse('{"error": "nope"}') }
      end

      def test_self_build_is_private
        assert_raises(NoMethodError) { Response.build({}) }
      end

      def test_asin_is_valid
        assert_equal "B0GSJ5HZCR", subject.products.first.asin
      end

      def test_product_picks_only_product
        assert_equal "B0GSJ5HZCR", subject.product.asin
      end

      def test_product_rejects_many_products
        response = subject.with(products: subject.products * 2)

        assert_raises(RuntimeError) { response.product }
      end

      def test_asin
        assert_equal "B0GSJ5HZCR", subject.asin
      end
    end
  end
end
