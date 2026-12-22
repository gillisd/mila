require_relative "../../test_helper"

module Mila
  module Keepa
    class ClientTest < ::Minitest::Test
      include Support::Rescue

      def subject
        @subject ||= Client.new
      end

      def fake
        @fake ||= load_fixture("keepacache.json", format: :string)
      end

      def test_fetch_product_response
        Shell.stub :capture, fake do
          response = subject.fetch_product_response("B0GSJ5HZCR")

          assert_instance_of Response, response
        end
      end

      def test_fetch_product_response_runs_keepaclient
        command = nil
        Shell.stub :capture, ->(*args) { (command = args) && fake } do
          subject.fetch_product_response("B0GSJ5HZCR")
        end

        assert_equal ["keepaclient", "B0GSJ5HZCR"], command
      end

      def test_fetch_product_response_raises_keepa_error_when_keepaclient_fails
        failure = Mila::Shell::CommandError.new("keepaclient exited with status 1")

        Shell.stub(:capture, ->(*) { raise failure }) do
          assert_kind_of(Mila::Keepa::Error, error_from { subject.fetch_product_response("B0") })
        end
      end

      def test_fetch_product_response_raises_the_error_keepaclient_printed
        failure = Mila::Shell::CommandError.new("keepaclient exited with status 1",
                                                stdout: '{"error": {"message": "Unknown ASIN"}}')

        Shell.stub(:capture, ->(*) { raise failure }) do
          assert_equal "Unknown ASIN", error_from { subject.fetch_product_response("B0") }.message
        end
      end

      def test_fetch_product_response_names_the_command_when_keepaclient_printed_no_error
        failure = Mila::Shell::CommandError.new("keepaclient exited with status 1", stdout: "Traceback")

        Shell.stub(:capture, ->(*) { raise failure }) do
          assert_equal "keepaclient exited with status 1", error_from { subject.fetch_product_response("B0") }.message
        end
      end

      def test_fetch_product_response_keeps_the_command_error_as_cause
        failure = Mila::Shell::CommandError.new("keepaclient exited with status 1")

        Shell.stub(:capture, ->(*) { raise failure }) do
          assert_same failure, error_from { subject.fetch_product_response("B0") }.cause
        end
      end

      def test_does_not_take_on_the_shell_methods
        refute_respond_to subject, :capture, true
      end
    end
  end
end
