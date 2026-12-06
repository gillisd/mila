module Mila
  module Testing
    module Support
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
          using Mila::Refinements::String

          # Returns the path of the file as a `Pathname`.
          #
          # ```
          # with_fixture("order.json") { it.pathname } # => #<Pathname:/project/test/support/fixtures/order.json>
          # ```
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
      end
    end
  end
end
