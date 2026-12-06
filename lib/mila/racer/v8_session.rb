require "mini_racer"

module Mila
  module Racer
    ##
    # A V8 context holding JavaScript source whose functions can be called
    # from Ruby. The context starts warming up as soon as the session exists.
    class V8Session
      def initialize
        @queue = Queue.new
        @thread = Thread.new { @queue << MiniRacer::Context.new }
        @body = nil
      end

      def context
        @context ||= @queue.pop
      end

      ##
      # Evaluates the JavaScript source the block returns.
      def eval_inline(&)
        raise ArgumentError, "Cannot add source to a session with a body" if @body

        @body = JS::Body::Inline.new.tap { it.open(&) }
        context.eval(@body.load)
      end

      ##
      # Calls the JavaScript function +function_name+ with +args+.
      def call(function_name, *args)
        context.call(function_name.to_s, *args)
      end
    end
  end
end
