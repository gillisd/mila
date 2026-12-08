require_relative "../../../test_helper"

module Mila
  module Testing
    module Support
      class FixturesTest < ::Minitest::Test
        include Fixtures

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

        def test_load_fixture_as_hash
          tmpdir.join("data.txt").write('{"id": 1}')
          fixture = stub(:fixture_dir, tmpdir) { load_fixture("data.txt", format: :hash) }

          assert_equal({ id: 1 }, fixture)
        end

        def test_fixture_dir_follows_the_convention
          assert_equal Pathname.pwd / "test/support/fixtures", fixture_dir
        end

        def test_self_at_reads_from_the_directory
          tmpdir.join("other.txt").write("other")
          reader = Object.new.extend(Fixtures.at(tmpdir))

          assert_equal "other", reader.load_fixture("other.txt")
        end

        def test_self_at_takes_a_string
          reader = Object.new.extend(Fixtures.at("/project/fixtures"))

          assert_equal Pathname("/project/fixtures"), reader.fixture_dir
        end

        def test_load_fixture_rejects_unknown_formats
          assert_raises(ArgumentError) { load_fixture("note.txt", format: :yaml) }
        end

        def test_load_fixture_rejects_missing_fixtures
          assert_raises(Errno::ENOENT) { load_fixture("missing.txt") }
        end

        def test_with_fixture_yields_a_file_proxy
          with_fixture("note.txt") { assert_instance_of Fixtures::FileProxy, it }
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
end
