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
        person_name = load_fixture("json_1.json").dig(:person, :name)

        assert_equal "John Doe", person_name
      end

      def test_load_fixture_json_as_string
        text = load_fixture("json_1.json", format: :string)

        assert_instance_of String, text
      end

      def test_load_fixture_jsonl
        records = load_fixture("lines.jsonl")

        assert_equal [{ id: 1 }, { id: 2 }], records
      end

      def test_load_fixture_jsonl_as_string
        text = load_fixture("lines.jsonl", format: :string)

        assert_equal %({"id": 1}\n{"id": 2}\n), text
      end

      def test_load_fixture_gzip
        html = load_fixture("json_2.html.gz")

        assert_includes html, "<!DOCTYPE html>"
      end

      def test_load_fixture_text
        text = load_fixture("note.txt")

        assert_equal "plain text\n", text
      end

      def test_load_fixture_reads_gzipped_json_as_json
        order = load_fixture("order.json.gz")

        assert_equal({ id: 1 }, order)
      end

      def test_load_fixture_inflates_a_gzipped_fixture_read_as_a_string
        text = load_fixture("order.json.gz", format: :string)

        assert_equal %({"id": 1}), text
      end

      def test_load_fixture_inflates_a_gzipped_fixture_read_as_json
        order = load_fixture("order.json.gz", format: :json)

        assert_equal({ id: 1 }, order)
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
        order = load_fixture("order.txt", format: :json)

        assert_equal({ id: 1 }, order)
      end

      def test_load_fixture_reads_an_upper_case_extension
        tmpdir.join("DATA.JSON").write('{"id": 1}')
        fixture = stub(:fixtures_dir, tmpdir) { load_fixture("DATA.JSON") }

        assert_equal({ id: 1 }, fixture)
      end

      def test_load_fixture_reads_any_file_as_jsonl
        records = load_fixture("order.txt", format: :jsonl)

        assert_equal [{ id: 1 }], records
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
        order = load_fixture("UPPER.JSON.GZ")

        assert_equal({ id: 1 }, order)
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
        size = with_fixture("note.txt", &:size)

        assert_equal 11, size
      end

      def test_with_fixture_takes_a_workdir
        tmpdir.join("other.txt").write("other")
        text = with_fixture("other.txt", workdir: tmpdir, &:read)

        assert_equal "other", text
      end

      def test_with_fixture_closes_the_file
        file = with_fixture("note.txt", &:__getobj__)

        assert_predicate file, :closed?
      end
    end
  end
end
