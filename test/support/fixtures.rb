module Support
  module Fixtures
    using Mila::Refinements::String

    DEFAULT_FIXTURE_PATHNAME = __dir__.to_pathname.join("fixtures").expand_path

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
        output_format = format == :auto ? it.extname : format

        case [it.basename, output_format]
        in _, :string
          it.read
        in _, /\.gz$/
          handle_gzip(it)
        in _, ".json"
          handle_json(it)
        in _, :auto
          it.read
        else
          raise ArgumentError, "Unsupported output format: #{output_format}"
        end
      end
    end

    def with_fixture(name)
      DEFAULT_FIXTURE_PATHNAME.join(name).open do
        yield FileProxy.new(it)
      end
    end

    private

    def handle_json(io)
      ::JSON.parse(io.read, symbolize_names: true)
    end

    def handle_gzip(io)
      Zlib::GzipReader.wrap(io, &:read)
    end
  end
end
