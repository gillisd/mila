module Mila
  module Testing
    module Fixtures
      # FileProxy is an open fixture file that also answers the methods of its `Pathname`.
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

        def_delegators :pathname, *(Pathname.public_instance_methods - Object.methods).grep_v(/\A_/)
      end
    end
  end
end
