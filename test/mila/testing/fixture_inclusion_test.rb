require_relative "../../test_helper"

module Mila
  module Testing
    class FixtureInclusionTest < ::Minitest::Test
      include Fixture
      include ::Support::Rescue

      def tmpdir
        @tmpdir ||= Pathname(Dir.mktmpdir)
      end

      def teardown
        FileUtils.rm_rf(@tmpdir) if @tmpdir
      end

      def configured_for(dir, &)
        Testing.stub(:configuration, Configuration.new.tap { it.fixtures_dir = dir }, &)
      end

      def reader_class_for(dir)
        configured_for(dir) { Class.new { include Fixture } }
      end

      def without_experimental_warnings
        begin
          enabled = Warning[:experimental]
          Warning[:experimental] = false
          yield
        ensure
          Warning[:experimental] = enabled
        end
      end

      def load_in_ractor(name)
        reader_class = reader_class_for(fixtures_dir)
        without_experimental_warnings do
          Ractor.new(reader_class, name) { |reader, file| reader.new.load_fixture(file) }.value
        end
      end

      def test_including_fixtures_before_configuring_names_the_missing_setting
        message = Mila::Testing.stub(:configuration, Configuration.new) do
          error_from { Class.new { include Mila::Testing::Fixture } }.message
        end

        assert_equal "configure Mila::Testing with a test_dir before including Mila::Testing::Fixture", message
      end

      def test_fixtures_dir_is_the_configured_directory
        assert_equal Testing.configuration.fixtures_dir, fixtures_dir
      end

      def test_including_class_reads_from_the_configured_directory
        tmpdir.join("other.txt").write("other")
        text = reader_class_for(tmpdir).new.load_fixture("other.txt")

        assert_equal "other", text
      end

      def test_including_class_keeps_its_directory_when_the_configuration_changes
        reader = reader_class_for("/first").new
        expected_directory = Pathname("/first")
        directory = configured_for("/second") { reader.fixtures_dir }

        assert_equal expected_directory, directory
      end

      def test_including_class_does_not_freeze_the_configuration
        configuration = Configuration.new.tap { it.fixtures_dir = "/first" }
        Testing.stub(:configuration, configuration) { Class.new { include Fixture } }

        refute_predicate configuration.fixtures_dir, :frozen?
      end

      def test_including_class_reads_its_directory_in_a_ractor
        reader_class = reader_class_for("/first")

        directory = without_experimental_warnings { Ractor.new(reader_class) { it.new.fixtures_dir }.value }
        expected_directory = Pathname("/first")

        assert_equal expected_directory, directory
      end

      def test_load_fixture_text_in_a_ractor
        text = load_in_ractor("note.txt")

        assert_equal "plain text\n", text
      end

      def test_load_fixture_json_in_a_ractor
        person_name = load_in_ractor("json_1.json").dig(:person, :name)

        assert_equal "John Doe", person_name
      end

      def test_load_fixture_jsonl_in_a_ractor
        records = load_in_ractor("lines.jsonl")

        assert_equal [{ id: 1 }, { id: 2 }], records
      end

      def test_load_fixture_gzip_in_a_ractor
        html = load_in_ractor("json_2.html.gz")

        assert_includes html, "<!DOCTYPE html>"
      end
    end
  end
end
