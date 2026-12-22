require_relative "../../test_helper"
require "minitest/spec"

module Mila
  module Minitest
    class MockRefutationTest < ::Minitest::Test
      parallelize_me!

      include MockRefutation
      include ::Minitest::Spec::DSL::InstanceMethods

      def setup
        @mock = ::Minitest::Mock.new
        @mock.expect(:call, true)
      end

      def capture_refutation_of(mock, message: nil)
        begin
          refute_mock mock, message
          nil
        rescue ::Minitest::Assertion => e
          e
        end
      end

      alias tally assertions

      def test_includes_without_minitest_mock
        script = <<~RUBY
          require "minitest"
          Class.new(Minitest::Test) { include Mila::Minitest::MockRefutation }
          print "included"
        RUBY

        output = Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir, "-r", "mila", "-e", script)

        assert_equal "included", output
      end

      def test_refute_mock_passes_when_expectation_unmet
        refute_mock @mock
      end

      def test_refute_mock_passes_when_partially_called
        @mock.expect(:call, true)
        @mock.call

        refute_mock @mock
      end

      def test_refute_mock_fails_when_all_expectations_met
        @mock.call
        failure = capture_refutation_of(@mock)

        assert_instance_of ::Minitest::Assertion, failure
      end

      def test_refute_mock_failure_message
        @mock.call
        failure = capture_refutation_of(@mock)

        assert_equal "Expected mock to have unmet expectations, but all were met.", failure.message
      end

      def test_refute_mock_prepends_custom_message
        @mock.call
        failure = capture_refutation_of(@mock, message: "should skip call")

        assert_match(/\Ashould skip call\.\n/, failure.message)
      end

      def test_refute_mock_fails_on_empty_mock
        failure = capture_refutation_of(::Minitest::Mock.new)

        assert_instance_of ::Minitest::Assertion, failure
      end

      def test_refute_mock_counts_one_assertion
        before = tally
        capture_refutation_of(@mock)

        assert_equal before + 1, tally
      end

      def test_wont_verify_passes_for_a_mock_with_unmet_expectations
        _(@mock).wont_verify
      end

      def test_wont_verify_fails_for_a_fully_verified_mock
        assert_raises(::Minitest::Assertion) { _(::Minitest::Mock.new).wont_verify }
      end
    end
  end
end
