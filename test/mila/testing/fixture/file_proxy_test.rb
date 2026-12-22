require_relative "../../../test_helper"

module Mila
  module Testing
    module Fixture
      class FileProxyTest < ::Minitest::Test
        parallelize_me!

        def path
          Testing.configuration.fixtures_dir / "note.txt"
        end

        def with_subject(&)
          path.open { yield FileProxy.new(it) }
        end

        def test_content_reads_the_same_text_twice
          with_subject { assert_equal ["plain text\n"] * 2, [it.content, it.content] }
        end

        def test_content_reads_the_whole_file_after_a_read
          with_subject do
            it.read

            assert_equal "plain text\n", it.content
          end
        end

        def test_pathname
          with_subject { assert_equal path, it.pathname }
        end

        def test_delegates_pathname_methods
          with_subject { assert_equal ".txt", it.extname }
        end

        def test_delegates_pathname_methods_with_arguments
          with_subject do
            basename = it.basename(".txt")

            assert_equal "note", basename.to_s
          end
        end

        def test_delegates_pathname_methods_with_blocks
          with_subject { assert_equal ["plain text\n"], it.each_line.to_a }
        end

        def test_reads_through_the_pathname
          with_subject { assert_equal "plain text\n", it.read }
        end

        def test_read_continues_through_the_open_file
          with_subject do
            chunks = [it.read(3), it.read(4)]

            assert_equal ["pla", "in t"], chunks
          end
        end

        def test_delegates_file_methods
          with_subject { refute_predicate it, :closed? }
        end
      end
    end
  end
end
