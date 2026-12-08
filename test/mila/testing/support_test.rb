require_relative "../../test_helper"

module Mila
  module Testing
    class SupportTest < ::Minitest::Test
      include Testing::Support

      Project = Module.new do
        include Testing::Support

        test_root_dir "/project/test"
      end

      subject { Object.new }

      class Greeting < ::Minitest::Test
        include Testing::Support

        subject { name.upcase }
      end

      class Absence < ::Minitest::Test
        include Testing::Support

        subject { tally.push(nil).last }

        def tally
          @tally ||= []
        end
      end

      def test_subject_runs_in_the_test
        assert_equal "HELLO", Greeting.new("hello").subject
      end

      def test_subject_memoizes_nil
        absence = Absence.new("absence")
        2.times { absence.subject }

        assert_equal [nil], absence.tally
      end

      def test_subject
        assert_instance_of Object, subject
      end

      def test_subject_is_memoized
        assert_same subject, subject
      end

      def test_subject_is_per_instance
        refute_same subject, self.class.new(name).subject
      end

      def test_self_test_root_dir
        assert_equal Pathname("/project/test"), Project.test_root_dir
      end

      def test_self_test_root_dir_is_expanded
        project = Module.new { include Testing::Support }
        project.test_root_dir "test"

        assert_equal Pathname.pwd / "test", project.test_root_dir
      end

      def test_self_test_dir
        assert_equal Pathname("/project/test"), Project.test_dir
      end

      def test_self_support_dir
        assert_equal Pathname("/project/test/support"), Project.support_dir
      end

      def test_self_test_root_dir_binds_fixtures_to_the_project
        reader = Object.new.extend(Project::Fixtures)

        assert_equal Pathname("/project/test/support/fixtures"), reader.fixture_dir
      end

      def test_self_fixture_dir
        assert_equal Pathname("/project/test/support/fixtures"), Project.fixture_dir
      end

      def test_self_root_dir
        assert_equal Pathname("/project"), Project.root_dir
      end

      def test_self_lib_dir
        assert_equal Pathname("/project/lib"), Project.lib_dir
      end

      def test_self_lib_entrypoint
        assert_equal "/project/lib/mila", Project.lib_entrypoint
      end
    end
  end
end
