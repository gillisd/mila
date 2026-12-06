module Mila
  module Testing
    module Support
      ##
      # Loads the files kept in a project's fixture directory.
      module Fixtures
        READERS = {
          ".json" => :handle_json,
          ".jsonl" => :handle_jsonl,
          ".gz" => :handle_gzip,
        }.freeze

        ##
        # The content of the fixture called +name+. By default the file
        # extension decides how it is read: JSON becomes a Hash, JSON lines an
        # Array of them, and gzip is inflated. The formats +:string+ and
        # +:hash+ read the fixture as is or as JSON whatever its extension.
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
