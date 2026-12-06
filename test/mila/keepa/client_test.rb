require_relative "../../test_helper"

module Mila
  module Keepa
    class ClientTest < ::Minitest::Test
      include Support::Fixtures

      def subject
        @subject ||= Client.new
      end

      def fake
        @fake ||= load_fixture("keepacache.json", format: :string)
      end

      def test_fetch_product_response
        subject.stub :shellout, fake do
          assert_instance_of Response, subject.fetch_product_response("B0GSJ5HZCR")
        end
      end

      def test_fetch_product_response_runs_keepaclient
        command = nil
        subject.stub :capture, ->(*args) { (command = args) && fake } do
          subject.fetch_product_response("B0GSJ5HZCR")
        end

        assert_equal ["keepaclient", "B0GSJ5HZCR"], command
      end
    end
  end
end
