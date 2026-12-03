module Support
  module Fixtures
    using Mila::Refinements::String

    class FileProxy < SimpleDelegator
      using Mila::Refinements::String

      def pathname
        __getobj__.path.to_pathname
      end

      (Pathname.public_instance_methods - Object.methods).each do |m|
        next if m.to_s.start_with?("_")

        define_method(m) do |*args, &block|
          pathname.send(m, *args, &block)
        end
      end
    end

    def load_fixture(name, format: :auto)
      with_fixture(name) do
        output_format = format

        case [it.basename, output_format, it.extname]
        in _, :string, _
          it.read
        in _, :hash, _
          handle_json(it)
        in _, _, ".json"
          handle_json(it)
        in _, _, ".jsonl"
          handle_jsonl(it)
        in _, fmt, /\.gz$/
          handle_gzip(it)
            .then { public_send("handle_#{fmt}".to_sym, it) rescue it }
        in _, :auto
          it.read
        else
          raise ArgumentError, "Unsupported output format: #{output_format}"
        end
      end
    end

    def with_fixture(name, workdir: Support.fixture_dir)
      workdir.join(name).open do
        yield FileProxy.new(it)
      end
    end

    private

    def handle_jsonl(io)
      io
        .each_line
        .map(&:chomp)
        .map { StringIO.new it }
        .map { handle_json it }
    end

    def handle_json(io)
      ::JSON.parse(io.read, symbolize_names: true)
    end

    def handle_gzip(io)
      Zlib::GzipReader.wrap(io, &:read)
    end
  end
end
