module Mila
  # Racer runs JavaScript in V8. It needs the mini_racer gem.
  #
  # ```
  # Mila::Racer::V8Session.new.eval_inline { "6 * 7" } # => 42
  # ```
  #
  module Racer
    # V8Session runs JavaScript and calls its functions from Ruby. It needs the mini_racer gem.
    #
    # ```
    # session = Mila::Racer::V8Session.new
    # session.eval_inline { "function add(a, b) { return a + b }" }
    #
    # session.call(:add, 1, 2) # => 3
    # ```
    #
    class V8Session
      # Returns a session. Its V8 context starts warming up in the background.
      #
      # ```
      # session = Mila::Racer::V8Session.new
      # ```
      def initialize
        @queue = Queue.new
        @thread = Thread.new { @queue << MiniRacer::Context.new }
        @body = nil
      end

      # Returns the `MiniRacer::Context` of the session.
      #
      # ```
      # session.context.eval("add(2, 3)") # => 5
      # ```
      def context
        @context ||= @queue.pop
      end

      # Evaluates the JavaScript the block returns and returns its value.
      #
      # ```
      # Mila::Racer::V8Session.new.eval_inline { "6 * 7" } # => 42
      #
      # session = Mila::Racer::V8Session.new
      # session.eval_inline { "function add(a, b) { return a + b }" } # => nil
      # session.call(:add, 1, 2)                                      # => 3
      # ```
      #
      # A session takes source once.
      #
      # ```
      # session.eval_inline { "function subtract(a, b) { return a - b }" } # => raises ArgumentError
      # ```
      def eval_inline(&)
        raise ArgumentError, "Cannot add source to a session with a body" if @body

        @body = JS::Body::Inline.new.tap { it.open(&) }
        context.eval(@body.load)
      end

      # Calls a JavaScript function and returns its result.
      #
      # ```
      # session = Mila::Racer::V8Session.new
      # session.eval_inline { "function add(a, b) { return a + b }; function parse(s) { return JSON.parse(s) }" }
      #
      # session.call(:add, 1, 2)              # => 3
      # session.call("add", "a", "b")         # => "ab"
      # session.call(:parse, '{"a": [1, 2]}') # => {"a" => [1, 2]}
      # ```
      def call(function_name, *args)
        context.call(function_name.to_s, *args)
      end
    end
  end
end
