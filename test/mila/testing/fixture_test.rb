require_relative "../../test_helper"

module Mila
  module Testing
    class FixtureTest < ::Minitest::Test
      include Fixture
      include ::Support::Rescue

      def tmpdir
        @tmpdir ||= Pathname(Dir.mktmpdir)
      end

      def teardown
        FileUtils.rm_rf(@tmpdir) if @tmpdir
      end

      def test_load_fixture_json
        assert_equal "John Doe", load_fixture("json_1.json").dig(:person, :name)
      end

      def test_load_fixture_json_as_string
        assert_instance_of String, load_fixture("json_1.json", format: :string)
      end

      def test_load_fixture_jsonl
        assert_equal [{ id: 1 }, { id: 2 }], load_fixture("lines.jsonl")
      end

      def test_load_fixture_jsonl_as_string
        assert_equal %({"id": 1}\n{"id": 2}\n), load_fixture("lines.jsonl", format: :string)
      end

      def test_load_fixture_gzip
        assert_includes load_fixture("json_2.html.gz"), "<!DOCTYPE html>"
      end

      def test_load_fixture_text
        assert_equal "plain text\n", load_fixture("note.txt")
      end

      def test_load_fixture_reads_gzipped_json_as_json
        assert_equal({ id: 1 }, load_fixture("order.json.gz"))
      end

      def test_load_fixture_inflates_a_gzipped_fixture_read_as_a_string
        assert_equal %({"id": 1}), load_fixture("order.json.gz", format: :string)
      end

      def test_load_fixture_inflates_a_gzipped_fixture_read_as_json
        assert_equal({ id: 1 }, load_fixture("order.json.gz", format: :json))
      end

      def test_load_fixture_names_a_fixture_that_is_not_json
        assert_match(/\Abroken\.json: /, error_from { load_fixture("broken.json") }.message)
      end

      def test_load_fixture_names_the_line_of_a_jsonl_fixture_that_is_not_json
        assert_match(/\Abroken\.jsonl:2: /, error_from { load_fixture("broken.jsonl") }.message)
      end

      def test_load_fixture_names_the_line_of_a_gzipped_jsonl_fixture_that_is_not_json
        assert_match(/\Abroken\.jsonl:2: /, error_from { load_fixture("broken.jsonl.gz") }.message)
      end

      def test_load_fixture_reads_any_file_as_json
        assert_equal({ id: 1 }, load_fixture("order.txt", format: :json))
      end

      def test_including_fixtures_before_configuring_names_the_missing_setting
        message = Mila::Testing.stub(:configuration, Configuration.new) do
          error_from { Class.new { include Mila::Testing::Fixture } }.message
        end

        assert_equal "configure Mila::Testing with a test_dir before including Mila::Testing::Fixture", message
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

      def test_fixtures_dir_is_the_configured_directory
        assert_equal Testing.configuration.fixtures_dir, fixtures_dir
      end

      def test_including_class_reads_from_the_configured_directory
        tmpdir.join("other.txt").write("other")

        assert_equal "other", reader_class_for(tmpdir).new.load_fixture("other.txt")
      end

      def test_including_class_keeps_its_directory_when_the_configuration_changes
        reader = reader_class_for("/first").new

        assert_equal Pathname("/first"), configured_for("/second") { reader.fixtures_dir }
      end

      def test_including_class_does_not_freeze_the_configuration
        configuration = Configuration.new.tap { it.fixtures_dir = "/first" }
        Testing.stub(:configuration, configuration) { Class.new { include Fixture } }

        refute_predicate configuration.fixtures_dir, :frozen?
      end

      def test_including_class_reads_its_directory_in_a_ractor
        reader_class = reader_class_for("/first")

        directory = without_experimental_warnings { Ractor.new(reader_class) { it.new.fixtures_dir }.value }

        assert_equal Pathname("/first"), directory
      end

      def load_in_ractor(name)
        reader_class = reader_class_for(fixtures_dir)
        without_experimental_warnings do
          Ractor.new(reader_class, name) { |reader, file| reader.new.load_fixture(file) }.value
        end
      end

      def test_load_fixture_text_in_a_ractor
        assert_equal "plain text\n", load_in_ractor("note.txt")
      end

      def test_load_fixture_json_in_a_ractor
        assert_equal "John Doe", load_in_ractor("json_1.json").dig(:person, :name)
      end

      def test_load_fixture_jsonl_in_a_ractor
        assert_equal [{ id: 1 }, { id: 2 }], load_in_ractor("lines.jsonl")
      end

      def test_load_fixture_gzip_in_a_ractor
        assert_includes load_in_ractor("json_2.html.gz"), "<!DOCTYPE html>"
      end

      def test_load_fixture_reads_an_upper_case_extension
        tmpdir.join("DATA.JSON").write('{"id": 1}')
        fixture = stub(:fixtures_dir, tmpdir) { load_fixture("DATA.JSON") }

        assert_equal({ id: 1 }, fixture)
      end

      def test_load_fixture_reads_any_file_as_jsonl
        assert_equal [{ id: 1 }], load_fixture("order.txt", format: :jsonl)
      end

      def test_load_fixture_names_an_unknown_format
        assert_equal "Unsupported output format: nil", error_from { load_fixture("order.txt", format: nil) }.message
      end

      def test_load_fixture_names_a_gz_fixture_that_is_not_gzip
        assert_match(/\Aplain\.txt\.gz: /, error_from { load_fixture("plain.txt.gz") }.message)
      end

      def test_load_fixture_names_a_gz_fixture_with_corrupt_data
        assert_match(/\Acorrupt\.txt\.gz: /, error_from { load_fixture("corrupt.txt.gz") }.message)
      end

      def test_load_fixture_names_a_name_that_is_not_a_path
        assert_equal "fixture name must be a String or Pathname, not nil", error_from { load_fixture(nil) }.message
      end

      def test_load_fixture_reads_an_upper_case_gz_extension
        assert_equal({ id: 1 }, load_fixture("UPPER.JSON.GZ"))
      end

      def test_load_fixture_rejects_unknown_formats
        assert_raises(ArgumentError) { load_fixture("note.txt", format: :yaml) }
      end

      def test_load_fixture_rejects_missing_fixtures
        assert_raises(Errno::ENOENT) { load_fixture("missing.txt") }
      end

      def test_with_fixture_yields_a_file_proxy
        with_fixture("note.txt") { assert_instance_of Fixture::FileProxy, it }
      end

      def test_with_fixture_returns_the_block_result
        assert_equal 11, with_fixture("note.txt", &:size)
      end

      def test_with_fixture_takes_a_workdir
        tmpdir.join("other.txt").write("other")

        assert_equal "other", with_fixture("other.txt", workdir: tmpdir, &:read)
      end

      def test_with_fixture_closes_the_file
        file = with_fixture("note.txt", &:__getobj__)

        assert_predicate file, :closed?
      end
    end
  end
end
