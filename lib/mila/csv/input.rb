require "csv"

module Mila
  module CSV
    # Input reads CSV records from an IO a line at a time, so records arrive as soon as their line does, even
    # from a pipe that is still open.
    #
    # ```
    # input = Mila::CSV::Input.for(StringIO.new("id,total\n1,20\n"))
    #
    # input.each_record.to_a # => [{id: "1", total: "20"}]
    # input.each_record      # => #<Enumerator::Lazy: ...>
    # ```
    #
    class Input < Data.define(:io, :headers, :options)
      BYTE_ORDER_MARK = 0xFEFF.chr(Encoding::UTF_8)
      private_constant :BYTE_ORDER_MARK

      # Returns an input that reads records from `io`, taking any `CSV` option except those for writing.
      #
      # ```
      # Mila::CSV::Input.for(StringIO.new("a,b\n1,2\n")).each_record.to_a                   # => [{a: "1", b: "2"}]
      # Mila::CSV::Input.for(StringIO.new("1,2\n"), headers: false).each_record.to_a       # => [["1", "2"]]
      # Mila::CSV::Input.for(StringIO.new("1,2\n"), headers: [:a, :b]).each_record.to_a   # => [{a: "1", b: "2"}]
      # Mila::CSV::Input.for(StringIO.new("a\n1\n"), converters: :numeric).each_record.to_a # => [{a: 1}]
      # Mila::CSV::Input.for("a,b")                                                        # => raises ArgumentError
      # ```
      def self.for(io, headers: true, **options)
        new(io:, headers:, options:)
      end

      def initialize(io:, headers:, options:) # :nodoc:
        raise ArgumentError, "io must read lines with gets, not #{io.inspect}" unless io.respond_to?(:gets)
        unless headers in true | false | Array
          raise ArgumentError, "headers must be true, false or an Array, not #{headers.inspect}"
        end
        if headers.is_a?(Array) && !headers.all? { it in String | Symbol }
          raise ArgumentError, "headers must name columns with Strings or Symbols, not #{headers.inspect}"
        end

        super
      end

      # Yields each record and returns the input, or returns the records as an `Enumerator::Lazy`, which reads
      # a line only when the next record is asked for. A record is a hash keyed by the header line's names, as
      # symbols, or by the given headers; with `headers: false`, it is an array of the line's fields.
      #
      # ```
      # input = Mila::CSV::Input.for(StringIO.new("id,total\n1,20\n2,5\n"))
      #
      # input.each_record.select { it[:total].to_i > 10 }.to_a # => [{id: "1", total: "20"}]
      #
      # Mila::CSV::Input.for(StringIO.new("a,b\n1\n")).each_record.to_a     # => [{a: "1", b: nil}]
      # Mila::CSV::Input.for(StringIO.new("a,b\n1,2,3\n")).each_record.to_a
      # # => raises Mila::CSV::Error, "row 2 has 3 fields but the header names 2 columns"
      # Mila::CSV::Input.for(StringIO.new("a,a\n1,2\n")).each_record.to_a
      # # => raises Mila::CSV::Error, "header names :a twice"
      # ```
      def each_record(&block)
        return enum_for(__method__).lazy unless block

        names = given_names
        each_text do |text, line|
          next names = read_names(text) if names.nil?

          yield build_record(parse(text), names:, line:)
        end
        self
      end

      private

      def given_names
        case headers
        in Array then headers.map(&:to_sym)
        in false then false
        in true then nil
        end
      end

      def each_text
        line = 0
        while (text = io.gets)
          line += 1
          start = line
          text = text.delete_prefix(BYTE_ORDER_MARK) if start == 1
          next if text.chomp.empty?

          line += gather_quoted(text)
          yield text, start
        end
      end

      def gather_quoted(text)
        added = 0
        while quote_open?(text) && (more = io.gets)
          text << more
          added += 1
        end
        added
      end

      def quote_open?(text)
        quote_char = options.fetch(:quote_char, '"')
        !quote_char.nil? && text.scan(quote_char).size.odd?
      end

      def parse(text)
        ::CSV.parse_line(text, **options) || []
      end

      def read_names(text)
        names = ::CSV.parse_line(text, **options.except(:converters)).map { it.to_s.to_sym }
        repeated, count = names.tally.find { |_, count| count > 1 }
        return names unless repeated

        raise Error, "header names #{repeated.inspect} #{count == 2 ? "twice" : "#{count} times"}"
      end

      def build_record(fields, names:, line:)
        return fields unless names

        if fields.size > names.size
          columns = names.size == 1 ? "column" : "columns"
          raise Error, "row #{line} has #{fields.size} fields but the header names #{names.size} #{columns}"
        end

        names.zip(fields).to_h
      end
    end
  end
end
