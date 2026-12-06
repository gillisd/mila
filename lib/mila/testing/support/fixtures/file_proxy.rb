module Mila
  module Testing
    module Support
      module Fixtures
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
      end
    end
  end
end
