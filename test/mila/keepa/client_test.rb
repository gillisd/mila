# frozen_string_literal: true

require_relative '../../test_helper'

module Mila
  module Keepa
    class ClientTest < ::Minitest::Test
      include Support::Fixtures

      def subject
        @client ||= Client.new
      end

      def test_fetch_product_response
        asin = 'B0GSJ5HZCR'
        fake = load_fixture("keepacache.json", format: :string)

        subject.stub :shellout, fake do
          response = subject.fetch_product_response(asin)
          assert_instance_of Response, response
        end
      end
    end
  end
end
