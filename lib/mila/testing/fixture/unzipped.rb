module Mila
  module Testing
    module Fixture
      # Unzipped is the text of a gzipped fixture, which answers like the fixture it was inflated from.
      #
      # ```
      # with_fixture("order.json.gz") do |file|
      #   gunzipped = Unzipped.new(file.pathname.sub_ext(""), Zlib::GzipReader.wrap(file, &:read))
      #   gunzipped.extname  # => ".json"
      #   gunzipped.basename # => #<Pathname:order.json>
      #   gunzipped.read     # => "{\"id\": 1}\n"
      # end
      # ```
      #
      class Unzipped < Data.define(:pathname, :read)
        extend Forwardable

        def_delegators :pathname, :extname, :basename

        def each_line(&)
          read.each_line(&)
        end
      end
    end
  end
end
