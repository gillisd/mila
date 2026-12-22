require "json"
require "zlib"

module Mila
  module Testing
    # Fixture loads the files in the fixture directory of a project. A test class that includes
    # it keeps its own copy of the directory configured at that moment.
    #
    # ```
    # # test/test_helper.rb
    # Mila::Testing.configure do |c|
    #   c.test_dir = __dir__
    # end
    #
    # class ImportTest < Minitest::Test
    #   include Mila::Testing::Fixture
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
    module Fixture
      # The private method that reads a fixture, for each file extension that is not read as text.
      #
      # ```
      # Mila::Testing::Fixture::READERS[".jsonl"] # => :read_json_lines
      # Mila::Testing::Fixture::READERS[".txt"]   # => nil
      # ```
      READERS = {
        ".json" => :read_json,
        ".jsonl" => :read_json_lines,
      }.freeze

      # The private method that reads a fixture, for each `format:` other than `:auto`.
      #
      # ```
      # Mila::Testing::Fixture::FORMATS[:jsonl] # => :read_json_lines
      # ```
      FORMATS = {
        string: :read_text,
        json: :read_json,
        jsonl: :read_json_lines,
      }.freeze

      def self.included(base) # :nodoc:
        super
        dir = Ractor.make_shareable(configured_fixtures_dir, copy: true)
        base.include(Module.new { define_method(:fixtures_dir, &Ractor.shareable_proc { dir }) })
      end

      def self.configured_fixtures_dir # :nodoc:
        begin
          Testing.configuration.fixtures_dir
        rescue Error
          raise Error, "configure Mila::Testing with a test_dir before including #{name}"
        end
      end
      private_class_method :configured_fixtures_dir

      # Returns the content of a fixture, inflated if it is gzipped, then read according to its file
      # extension or to `format`.
      #
      # ```
      # load_fixture("order.json")    # => {id: 1, total: 20}
      # load_fixture("orders.jsonl")  # => [{id: 1}, {id: 2}]
      # load_fixture("page.html.gz")  # => "<html>...</html>"
      # load_fixture("order.json.gz") # => {id: 1}
      # load_fixture("note.txt")      # => "plain text\n"
      # load_fixture("ORDER.JSON")    # => {id: 1, total: 20}
      #
      # load_fixture("order.json", format: :string)    # => "{\"id\": 1, \"total\": 20}\n"
      # load_fixture("order.txt", format: :json)       # => {id: 1, total: 20}
      # load_fixture("order.json.gz", format: :string) # => "{\"id\": 1}"
      # load_fixture("orders.txt", format: :jsonl)     # => [{id: 1}, {id: 2}]
      # load_fixture("order.json", format: :xml)       # => raises ArgumentError
      # load_fixture("broken.json")                    # => raises JSON::ParserError: "broken.json: .."
      # ```
      def load_fixture(name, format: :auto)
        with_fixture(name) do
          inflated = inflate(it)
          read_fixture(inflated, format:)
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
        unless name in String | Pathname
          raise ArgumentError, "fixture name must be a String or Pathname, not #{name.inspect}"
        end

        workdir.join(name).open do
          yield FileProxy.new(it)
        end
      end

      private

      def read_fixture(io, format:)
        return read_auto(io) if format == :auto

        reader = FORMATS.fetch(format) { raise ArgumentError, "Unsupported output format: #{format.inspect}" }
        send(reader, io)
      end

      def inflate(io)
        io.extname.downcase == ".gz" ? inflate_gzip(io) : io
      end

      def read_auto(io)
        reader = READERS.fetch(io.extname.downcase, :read_text)
        send(reader, io)
      end

      def read_text(io)
        io.content
      end

      def read_json_lines(io)
        io
          .each_line
          .with_index(1)
          .map { |line, number| naming_json_failures("#{io.basename}:#{number}") { parse_json(line) } }
      end

      def read_json(io)
        naming_json_failures(io.basename) { parse_json(io.content) }
      end

      def inflate_gzip(io)
        begin
          pathname = io.pathname.sub_ext("")
          content = Zlib::GzipReader.wrap(io, &:read)
          InflatedFile.new(pathname:, content:)
        rescue Zlib::Error => e
          raise e.class, "#{io.basename}: #{e.message}"
        end
      end

      def parse_json(text)
        ::JSON.parse(text, symbolize_names: true)
      end

      def naming_json_failures(label)
        begin
          yield
        rescue ::JSON::ParserError => e
          raise e.class, "#{label}: #{e.message}"
        end
      end
    end
  end
end
