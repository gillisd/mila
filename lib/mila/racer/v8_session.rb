module Mila
  # Racer runs JavaScript in V8 with the mini_racer gem.
  #
  # ```
  # Mila::Racer::V8Session.new.eval_inline { "6 * 7" } # => 42
  # ```
  #
  module Racer
    # V8Session runs JavaScript and calls its functions from Ruby with the mini_racer gem.
    #
    # ```
    # session = Mila::Racer::V8Session.new
    # session.eval_inline { "function add(a, b) { return a + b }" }
    #
    # session.call(:add, 1, 2) # => 3
    # ```
    #
    class V8Session
      # Returns a session whose V8 context warms up in the background.
      #
      # ```
      # session = Mila::Racer::V8Session.new
      # ```
      def initialize
        require "mini_racer"
        @thread = Thread.new do
          Thread.current.report_on_exception = false
          MiniRacer::Context.new
        end
        @source = nil
      end

      # Evaluates the JavaScript the block returns and returns its value.
      #
      # ```
      # Mila::Racer::V8Session.new.eval_inline { "6 * 7" } # => 42
      #
      # session = Mila::Racer::V8Session.new
      # session.eval_inline { "function add(a, b) { return a + b }" } # => nil
      # session.call(:add, 1, 2)                                      # => 3
      #
      # session.eval_inline { "function subtract(a, b) { return a - b }" } # => raises ArgumentError
      # ```
      def eval_inline
        raise ArgumentError, "Cannot add source to a session with a body" if @source
        raise ArgumentError, "eval_inline needs a block that returns JavaScript source" unless block_given?

        source = yield
        raise ArgumentError, "eval_inline needs JavaScript source, not #{source.inspect}" unless source.is_a?(String)

        context.eval(-source).tap { @source = -source }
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

      private

      def context
        @context ||= @thread.value
      end
    end
  end
end
