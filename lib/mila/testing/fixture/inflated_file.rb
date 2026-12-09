require "forwardable"

module Mila
  module Testing
    module Fixture
      # InflatedFile is a gzipped fixture after inflating, named like the file inside the archive.
      #
      # ```
      # with_fixture("order.json.gz") { load_fixture("order.json.gz") } # => {id: 1}
      # InflatedFile.new(pathname: Pathname("order.json"), content: "{}").extname # => ".json"
      # ```
      #
      class InflatedFile < Data.define(:pathname, :content)
        extend Forwardable

        def_delegators :pathname, :extname, :basename

        def each_line(&)
          content.each_line(&)
        end
      end
    end
  end
end
