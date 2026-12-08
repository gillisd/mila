module Mila
  module Testing
    # Fixtures loads the files in the fixture directory of a project. A test class that includes
    # it keeps its own copy of the directory configured at that moment.
    #
    # ```
    # # test/test_helper.rb
    # Mila::Testing.configure do |c|
    #   c.root_dir = __dir__
    # end
    #
    # class ImportTest < Minitest::Test
    #   include Mila::Testing::Fixtures
    #
    #   def test_import
    #     order = load_fixture("order.json") # reads test/support/fixtures/order.json
    #
    #     assert_equal 20, order[:total]
    #   end
    # end
    #
    # ImportTest.new("test_import").fixtures_dir # => #<Pathname:/project/test/support/fixtures>
    #
    # Mila::Testing.configure { it.fixtures_dir = "/elsewhere" }
    # ImportTest.new("test_import").fixtures_dir # => #<Pathname:/project/test/support/fixtures>
    # ```
    #
    module Fixtures
      # The private method that reads a fixture, for each file extension that is not read as text.
      #
      # ```
      # Mila::Testing::Fixtures::READERS[".jsonl"] # => :handle_jsonl
      # Mila::Testing::Fixtures::READERS[".txt"]   # => nil
      # ```
      READERS = {
        ".json" => :handle_json,
        ".jsonl" => :handle_jsonl,
        ".gz" => :handle_gzip,
      }.freeze

      def self.included(base) # :nodoc:
        super
        dir = Ractor.make_shareable(configured_fixtures_dir, copy: true)
        base.include(Module.new { define_method(:fixtures_dir, &Ractor.shareable_proc { dir }) })
      end

      def self.configured_fixtures_dir # :nodoc:
        Testing.configuration.fixtures_dir
      rescue Error
        raise Error, "configure Mila::Testing with a root_dir before including #{name}"
      end
      private_class_method :configured_fixtures_dir

      # Returns the content of a fixture, read according to its file extension.
      #
      # ```
      # load_fixture("order.json")   # => {id: 1, total: 20}
      # load_fixture("orders.jsonl") # => [{id: 1}, {id: 2}]
      # load_fixture("page.html.gz") # => "<html>...</html>"
      # load_fixture("order.json.gz") # => {id: 1}
      # load_fixture("note.txt")     # => "plain text\n"
      # load_fixture("ORDER.JSON")   # => {id: 1, total: 20}
      #
      # load_fixture("order.json", format: :string) # => "{\"id\": 1, \"total\": 20}\n"
      # load_fixture("order.txt", format: :json)    # => {id: 1, total: 20}
      # load_fixture("order.json", format: :xml)    # => raises ArgumentError
      # load_fixture("broken.json")                 # => raises JSON::ParserError: broken.json: unexpected end of input at line 1 column 7
      # ```
      def load_fixture(name, format: :auto)
        with_fixture(name) do
          case format
          in :string then it.read
          in :json then handle_json(it)
          in :auto then handle_auto(it)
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
      #
      # with_fixture("order.json", workdir: Pathname("test/data")) { it.read }
      # ```
      def with_fixture(name, workdir: fixtures_dir)
        workdir.join(name).open do
          yield FileProxy.new(it)
        end
      end

      private

      def handle_auto(io)
        send(READERS.fetch(io.extname.downcase, :handle_text), io)
      end

      def handle_text(io)
        io.read
      end

      def handle_jsonl(io)
        io
          .each_line
          .with_index(1)
          .map { |line, number| naming_json_failures("#{io.basename}:#{number}") { parse_json(line) } }
      end

      def handle_json(io)
        naming_json_failures(io.basename) { parse_json(io.read) }
      end

      def handle_gzip(io)
        handle_auto(unzipped(io))
      end

      def unzipped(io)
        inner_path = io.pathname.sub_ext("").to_s
        file = StringIO.new(Zlib::GzipReader.wrap(io, &:read))
        file.define_singleton_method(:path) { inner_path }
        FileProxy.new(file)
      end

      def parse_json(text)
        ::JSON.parse(text, symbolize_names: true)
      end

      def naming_json_failures(label)
        yield
      rescue ::JSON::ParserError => e
        raise e.class, "#{label}: #{e.message}"
      end
    end
  end
end
