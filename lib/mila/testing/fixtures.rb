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
        dir = Ractor.make_shareable(Testing.configuration.fixtures_dir, copy: true)
        base.include(Module.new { define_method(:fixtures_dir, &Ractor.shareable_proc { dir }) })
      end

      # Returns the content of a fixture, read according to its file extension.
      #
      # ```
      # load_fixture("order.json")   # => {id: 1, total: 20}
      # load_fixture("orders.jsonl") # => [{id: 1}, {id: 2}]
      # load_fixture("page.html.gz") # => "<html>...</html>"
      # load_fixture("note.txt")     # => "plain text\n"
      # load_fixture("ORDER.JSON")   # => {id: 1, total: 20}
      #
      # load_fixture("order.json", format: :string) # => "{\"id\": 1, \"total\": 20}\n"
      # load_fixture("order.txt", format: :hash)    # => {id: 1, total: 20}
      # load_fixture("order.json", format: :xml)    # => raises ArgumentError
      # ```
      def load_fixture(name, format: :auto)
        with_fixture(name) do
          case format
          in :string then it.read
          in :hash then handle_json(it)
          in :auto then send(READERS.fetch(it.extname.downcase, :handle_text), it)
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
