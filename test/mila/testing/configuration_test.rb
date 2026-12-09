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

      def test_dir_is_a_pathname
        subject.test_dir = "/project/test"

        assert_equal Pathname("/project/test"), subject.test_dir
      end

      def test_dir_is_expanded
        subject.test_dir = "test"

        assert_equal Pathname.pwd / "test", subject.test_dir
      end

      def test_dir_raises_until_configured
        assert_equal "test_dir is not configured", error_from { subject.test_dir }.message
      end

      def test_dir_raises_a_mila_error_until_configured
        assert_raises(Mila::Error) { subject.test_dir }
      end

      def test_support_dir
        subject.test_dir = "/project/test"

        assert_equal Pathname("/project/test/support"), subject.support_dir
      end

      def test_project_dir
        subject.test_dir = "/project/test"

        assert_equal Pathname("/project"), subject.project_dir
      end

      def test_lib_dir
        subject.test_dir = "/project/test"

        assert_equal Pathname("/project/lib"), subject.lib_dir
      end

      def test_fixtures_dir_defaults_to_support_fixtures
        subject.test_dir = "/project/test"

        assert_equal Pathname("/project/test/support/fixtures"), subject.fixtures_dir
      end

      def test_fixtures_dir_writer
        subject.fixtures_dir = "/project/data"

        assert_equal Pathname("/project/data"), subject.fixtures_dir
      end

      def test_fixtures_dir_raises_until_configured
        assert_raises(Mila::Error) { subject.fixtures_dir }
      end

      def test_include_helper_knows_subject
        assert_equal [:fixture, :subject], Configuration::HELPERS.keys
      end

      def test_include_helper_rejects_subject_under_rspec
        subject.framework = :rspec

        assert_equal "subject is a Minitest helper", error_from { subject.include_helper :subject }.message
      end

      def test_framework_writer_rejects_rspec_after_subject
        subject.include_helper :subject

        assert_equal "subject is a Minitest helper", error_from { subject.framework = :rspec }.message
      end

      def test_include_helper_takes_fixture_under_rspec
        subject.framework = :rspec

        assert_equal [Fixture], subject.include_helper(:fixture)
      end

      def test_include_helper_rejects_unknown_helpers
        assert_raises(ArgumentError) { subject.include_helper :factories }
      end

      def test_apply_includes_the_helpers_in_the_tests_of_the_framework
        tests = Class.new
        subject.fixtures_dir = "/project/data"
        subject.include_helper :fixture
        subject.stub(:tests, tests) { Testing.stub(:configuration, subject) { subject.apply } }

        assert_equal Pathname("/project/data"), tests.new.fixtures_dir
      end

      def test_apply_without_helpers_includes_nothing
        tests = Class.new
        subject.stub(:tests, tests) { subject.apply }

        assert_equal Class.new.included_modules, tests.included_modules
      end

      def test_apply_includes_a_helper_once
        assert_equal(1, configured_tests.ancestors.count { it.instance_methods(false) == [:fixtures_dir] })
      end

      def test_apply_keeps_the_fixture_directory_of_an_earlier_include
        assert_equal Pathname("/a/support/fixtures"), configured_tests.new.fixtures_dir
      end

      private

      def configured_tests
        tests = Class.new
        Mila::Testing.stub(:configuration, twice_configured) do
          twice_configured.stub(:tests, tests) { apply_around_a_change }
        end
        tests
      end

      def twice_configured
        @twice_configured ||= Configuration.new.tap do
          it.test_dir = "/a"
          it.include_helper :fixture
          it.include_helper :fixture
        end
      end

      def apply_around_a_change
        twice_configured.apply
        twice_configured.fixtures_dir = "/elsewhere"
        twice_configured.apply
      end
    end
  end
end
