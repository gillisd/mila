module Mila
  module Racer
    module JS
      module Body
        class Inline
          def initialize(body = "")
            @body = body
          end

          def open(&)
            @body = yield
          end

          def load
            @body
          end
        end
      end
    end
  end
end
