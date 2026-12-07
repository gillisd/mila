module Mila
  module Testing
    module Support
      # Fixtures loads the files in the fixture directory of a project. It needs a `Support`
      # module that declared its `test_root_dir`.
      #
      # ```
      # # test/test_helper.rb
      # module Support
      #   include Mila::Testing::Support
      #
      #   test_root_dir __dir__
      # end
      #
      # class ImportTest < Minitest::Test
      #   include Mila::Testing::Support::Fixtures
      #
      #   def test_import
      #     order = load_fixture("order.json") # reads test/support/fixtures/order.json
      #
      #     assert_equal 20, order[:total]
      #   end
      # end
      # ```
      #
      module Fixtures
        # The private method that reads a fixture, for each file extension that is not read as text.
        #
        # ```
        # Mila::Testing::Support::Fixtures::READERS[".jsonl"] # => :handle_jsonl
        # Mila::Testing::Support::Fixtures::READERS[".txt"]   # => nil
        # ```
        READERS = {
          ".json" => :handle_json,
          ".jsonl" => :handle_jsonl,
          ".gz" => :handle_gzip,
        }.freeze

        # Returns the content of a fixture, read according to its file extension.
        #
        # ```
        # load_fixture("order.json")   # => {id: 1, total: 20}
        # load_fixture("orders.jsonl") # => [{id: 1}, {id: 2}]
        # load_fixture("page.html.gz") # => "<html>...</html>"
        # load_fixture("note.txt")     # => "plain text\n"
        # ```
        #
        # The `format` overrides the file extension.
        #
        # ```
        # load_fixture("order.json", format: :string) # => "{\"id\": 1, \"total\": 20}\n"
        # load_fixture("order.txt", format: :hash)    # => {id: 1, total: 20}
        # load_fixture("order.json", format: :xml)    # => raises ArgumentError
        # ```
        def load_fixture(name, format: :auto)
          with_fixture(name) do
            case format
            in :string then it.read
            in :hash then handle_json(it)
            in :auto then send(READERS.fetch(it.extname, :handle_text), it)
            else raise ArgumentError, "Unsupported output format: #{format}"
            end
          end
        end

        # Opens a fixture, yields it as a FileProxy and returns what the block returns.
        #
        # ```
        # with_fixture("order.json") { it.read }     # => "{\"id\": 1, \"total\": 20}\n"
        # with_fixture("order.json") { it.extname }  # => ".json"
        # with_fixture("order.json") { it.basename } # => #<Pathname:order.json>
        # ```
        #
        # The `workdir` is the directory the fixture is in.
        #
        # ```
        # with_fixture("order.json", workdir: Pathname("test/data")) { it.read }
        # ```
        def with_fixture(name, workdir: ::Support.fixture_dir)
          workdir.join(name).open do
            yield FileProxy.new(it)
          end
        end

        private

        def handle_text(io)
          io.read
        end

        def handle_jsonl(io)
          io
            .each_line
            .map { ::JSON.parse(it, symbolize_names: true) }
        end

        def handle_json(io)
          ::JSON.parse(io.read, symbolize_names: true)
        end

        def handle_gzip(io)
          Zlib::GzipReader.wrap(io, &:read)
        end
      end
    end
  end
end
