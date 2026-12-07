module Mila
  module Racer
    # JS holds what describes JavaScript to a V8Session.
    #
    # ```
    # Mila::Racer::JS::Body::Inline.new("1 + 1").load # => "1 + 1"
    # ```
    #
    module JS
      # Body holds the kinds of JavaScript source a V8Session can evaluate.
      #
      # ```
      # Mila::Racer::JS::Body::Inline.new("1 + 1").load # => "1 + 1"
      # ```
      #
      module Body
        # Inline is JavaScript source held in a string.
        #
        # ```
        # body = Mila::Racer::JS::Body::Inline.new("function add(a, b) { return a + b }")
        #
        # body.load # => "function add(a, b) { return a + b }"
        # ```
        #
        class Inline
          # Returns a body with the given source.
          #
          # ```
          # Mila::Racer::JS::Body::Inline.new("1 + 1").load # => "1 + 1"
          # Mila::Racer::JS::Body::Inline.new.load          # => ""
          # ```
          def initialize(body = "")
            @body = body
          end

          # Replaces the source with what the block returns.
          #
          # ```
          # body = Mila::Racer::JS::Body::Inline.new
          #
          # body.open { "2 + 2" } # => "2 + 2"
          # body.load             # => "2 + 2"
          # ```
          def open(&)
            @body = yield
          end

          # Returns the source.
          #
          # ```
          # Mila::Racer::JS::Body::Inline.new("1 + 1").load # => "1 + 1"
          # ```
          def load
            @body
          end
        end
      end
    end
  end
end
