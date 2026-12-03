module Support
  module Fixtures
    using Mila::Refinements::String

    DEFAULT_FIXTURE_PATHNAME = __dir__.to_pathname.join('fixtures').expand_path

    class FileProxy < SimpleDelegator
      using Mila::Refinements::String

      def pathname
        __getobj__.path.to_pathname
      end

      (Pathname.public_instance_methods - Object.methods).each do |m|
        next if m.to_s.start_with?('_')
        define_method(m) do |*args, &block|
          pathname.send(m, *args, &block)
        end
      end
    end

    def load_fixture(name, format: :auto)
      with_fixture(name) do |io|
        output_format = format == :auto ? io.extname : format

        case [io.basename, output_format]
        in _, :string
          io.read
        in _, /\.gz$/
          handle_gzip(io)
        in _, '.json'
          handle_json(io)
        in _, :auto
          io.read
        else
          raise ArgumentError, "Unsupported output format: #{output_format}"
        end
      end
    end

    def with_fixture(name)
      DEFAULT_FIXTURE_PATHNAME.join(name).open do |io|
        yield FileProxy.new(io)
      end
    end

    private

    def handle_json(io)
      ::JSON.parse(io.read, symbolize_names: true)
    end

    def handle_gzip(io)
      Zlib::GzipReader.wrap(io) { |gz| gz.read }
    end
  end
end