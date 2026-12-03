# frozen_string_literal: true

require_relative '../../test_helper'

module Mila
  module Keepa
    class ResponseTest < ::Minitest::Test
      include Support::Fixtures

      def test_self_parse_cache_json
        string_subject = load_fixture "keepacache.json", format: :string
        response = Response.parse(string_subject)
        assert_equal 53590, response.tokens_left
      end

      def test_self_parse_payload_json
        load_fixture("keepacache.json", format: :hash) => { payload: }
        response = Response.parse(payload.to_json)
        assert_equal 53590, response.tokens_left
      end

      # instance_methods
      def subject
        @subject ||= (
          fixture = load_fixture("keepacache.json", format: :string)
          Response.parse(fixture)
        )
      end

      def test_asin_is_valid
        assert_equal "B0GSJ5HZCR", subject.products.first.asin
      end

      def test_product_picks_only_product
        assert_equal "B0GSJ5HZCR", subject.product.asin
      end

      def test_asin
        assert_equal "B0GSJ5HZCR", subject.asin
      end
    end
  end
end
