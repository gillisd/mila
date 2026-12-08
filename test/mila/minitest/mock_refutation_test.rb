require_relative "../../test_helper"
require "minitest/spec"

module Mila
  module Minitest
    class MockRefutationTest < ::Minitest::Test
      include MockRefutation
      include ::Minitest::Spec::DSL::InstanceMethods

      def setup
        @mock = ::Minitest::Mock.new
        @mock.expect(:call, true)
      end

      def refutation(mock, msg = nil)
        refute_mock mock, msg
        nil
      rescue ::Minitest::Assertion => e
        e
      end

      alias tally assertions

      def test_includes_without_minitest_spec
        script = <<~RUBY
          require "minitest"
          require "minitest/mock"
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

        assert_instance_of ::Minitest::Assertion, refutation(@mock)
      end

      def test_refute_mock_failure_message
        @mock.call

        assert_equal "Expected mock to have unmet expectations, but all were met.", refutation(@mock).message
      end

      def test_refute_mock_prepends_custom_message
        @mock.call

        assert_match(/\Ashould skip call\.\n/, refutation(@mock, "should skip call").message)
      end

      def test_refute_mock_fails_on_empty_mock
        assert_instance_of ::Minitest::Assertion, refutation(::Minitest::Mock.new)
      end

      def test_refute_mock_counts_one_assertion
        before = tally
        refutation(@mock)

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
