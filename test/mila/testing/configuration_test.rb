require_relative "../../test_helper"

module Mila
  module Testing
    class ConfigurationTest < ::Minitest::Test
      include ::Support::Rescue

      def subject
        @subject ||= Configuration.new
      end

      def test_framework_defaults_to_minitest
        assert_equal :minitest, subject.framework
      end

      def test_framework_writer
        subject.framework = :rspec

        assert_equal :rspec, subject.framework
      end

      def test_framework_writer_rejects_unknown_frameworks
        assert_raises(ArgumentError) { subject.framework = :cucumber }
      end

      def test_root_dir_is_a_pathname
        subject.root_dir = "/project/test"

        assert_equal Pathname("/project/test"), subject.root_dir
      end

      def test_root_dir_is_expanded
        subject.root_dir = "test"

        assert_equal Pathname.pwd / "test", subject.root_dir
      end

      def test_root_dir_raises_until_configured
        assert_equal "root_dir is not configured", error_from { subject.root_dir }.message
      end

      def test_root_dir_raises_a_mila_error_until_configured
        assert_raises(Mila::Error) { subject.root_dir }
      end

      def test_support_dir
        subject.root_dir = "/project/test"

        assert_equal Pathname("/project/test/support"), subject.support_dir
      end

      def test_project_dir
        subject.root_dir = "/project/test"

        assert_equal Pathname("/project"), subject.project_dir
      end

      def test_lib_dir
        subject.root_dir = "/project/test"

        assert_equal Pathname("/project/lib"), subject.lib_dir
      end

      def test_fixtures_dir_defaults_to_support_fixtures
        subject.root_dir = "/project/test"

        assert_equal Pathname("/project/test/support/fixtures"), subject.fixtures_dir
      end

      def test_fixtures_dir_writer
        subject.fixtures_dir = "/project/data"

        assert_equal Pathname("/project/data"), subject.fixtures_dir
      end

      def test_fixtures_dir_raises_until_configured
        assert_raises(Mila::Error) { subject.fixtures_dir }
      end

      def test_include_helper_rejects_unknown_helpers
        assert_raises(ArgumentError) { subject.include_helper :factories }
      end

      def test_apply_includes_the_helpers_in_the_tests_of_the_framework
        tests = Class.new
        subject.fixtures_dir = "/project/data"
        subject.include_helper :fixtures
        subject.stub(:tests, tests) { Testing.stub(:configuration, subject) { subject.apply } }

        assert_equal Pathname("/project/data"), tests.new.fixtures_dir
      end

      def test_apply_without_helpers
        assert_empty subject.apply
      end
    end
  end
end
