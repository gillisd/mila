module Mila
  module CSV
    # LineStream hands an IO to stdlib CSV a line at a time and never says whether the IO has ended, so the parser
    # never waits for a byte past the line it parses: a row arrives as soon as its line does, even from a pipe
    # that is still open. It drops a byte order mark from the start, whatever the IO's encoding.
    #
    # ```
    # ::CSV.new(Mila::CSV::LineStream.new($stdin)).shift # => the first row, as soon as its line arrives
    # ```
    #
    class LineStream # :nodoc:
      BYTE_ORDER_MARK = [0xEF, 0xBB, 0xBF].pack("C*")
      private_constant :BYTE_ORDER_MARK

      def initialize(io)
        @io = io
        @started = false
      end

      # Returns the next line of the IO, or nil at its end. The parser's separator and limit are ignored: a line
      # is never longer than what the IO already holds.
      def gets(*)
        line = @io.gets
        return line if line.nil? || @started

        @started = true
        line.b.start_with?(BYTE_ORDER_MARK) ? line.byteslice(BYTE_ORDER_MARK.bytesize..) : line
      end

      # Returns the encoding the IO reads in, so the parser reads in it too.
      def external_encoding
        @io.respond_to?(:external_encoding) ? @io.external_encoding : Encoding.default_external
      end

      # Returns the encoding the IO converts to, if any.
      def internal_encoding
        @io.respond_to?(:internal_encoding) ? @io.internal_encoding : nil
      end
    end
    private_constant :LineStream
  end
end
