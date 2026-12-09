require "delegate"
require "forwardable"

module Mila
  module Testing
    module Fixture
      # FileProxy is an open fixture file that also answers `extname`, `basename` and `dirname`.
      #
      # ```
      # with_fixture("order.json") do |file|
      #   file.read     # => "{\"id\": 1, \"total\": 20}\n"
      #   file.extname  # => ".json"
      #   file.basename # => #<Pathname:order.json>
      # end
      # ```
      #
      class FileProxy < SimpleDelegator
        extend Forwardable

        using Mila::Refinements::String

        # Returns the path of the file as a `Pathname`.
        #
        # ```
        # with_fixture("order.json") { it.pathname } # => #<Pathname:/project/test/support/fixtures/order.json>
        # ```
        def pathname
          __getobj__.path.to_pathname
        end

        # Returns what is in the file, the same text however often it is asked.
        #
        # ```
        # with_fixture("order.json") { it.content }           # => "{\"id\": 1, \"total\": 20}\n"
        # with_fixture("note.txt") { [it.content, it.content] } # => ["plain text\n", "plain text\n"]
        # ```
        def content
          @content ||= __getobj__.tap(&:rewind).read
        end

        def_delegators :pathname, :extname, :basename, :dirname
      end
    end
  end
end
