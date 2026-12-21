require "csv"

module Mila
  module CSV
    # Input reads the records of a String, an IO or a Pathname through Ruby's `CSV`, with any option of `CSV.new`.
    class Input < Data.define(:source, :options) # :nodoc:
      SYMBOL_HEADER = lambda do
        name = it.encode(Encoding::UTF_8).downcase.gsub(/[^[:word:]\s]/, "").strip.gsub(/\s+/, "_")
        return name.to_sym unless name.empty?

        it.strip.empty? ? nil : it.strip.to_sym
      rescue EncodingError => e
        raise Error, "header #{it.inspect} cannot be read as a symbol: #{e.message}"
      end
      private_constant :SYMBOL_HEADER

      # Returns the input that reads `source`, by default as hashes keyed by the header line's names as symbols.
      def self.for(source, **options)
        options = { headers: true, **options }
        options = { header_converters: SYMBOL_HEADER, **options } if options[:headers] == true
        new(source:, options: Conversion.guard_options(options))
      end

      def initialize(source:, options:)
        super
        verify_headers
      end

      # Yields each record, or returns an Enumerator of them.
      def each
        return enum_for(:each) unless block_given?

        open_csv do
          rows = it.each
          while (row = read_next(rows))
            yield options[:headers] ? build_record(row, names: it.headers) : row
          end
        end
        self
      end

      private

      # Raises ArgumentError unless the given `headers` name every column, each once.
      def verify_headers
        names = split_headers
        return unless names.is_a?(Array)
        return if named_once?(names)

        raise ArgumentError, "headers must name each column once, not #{options[:headers].inspect}"
      end

      # Returns whether `names` are text, none blank, and none repeated.
      def named_once?(names)
        texts = names.map { it.to_s.strip if it in String | Symbol }
        texts.any? && texts.none? { it.nil? || it.empty? } && texts.uniq.size == texts.size
      end

      # Returns the given headers as names, splitting a String as one CSV line.
      def split_headers
        headers = options[:headers]
        return headers unless headers.is_a?(::String)

        begin
          ::CSV.parse_line(headers, **options.slice(:col_sep, :quote_char)).to_a
        rescue ::CSV::MalformedCSVError => e
          raise ArgumentError, "headers must be one CSV line, not #{headers.inspect}: #{e.message}"
        end
      end

      # Yields a `CSV` reading the source, closing it afterwards when it opened a file.
      def open_csv(&)
        return ::CSV.open(source, **options, &) if source.is_a?(::Pathname)

        yield ::CSV.new(source, **options)
      end

      # Returns the next of `rows`, or nil after the last, raising bad CSV as Mila::CSV::Error.
      def read_next(rows)
        begin
          rows.next
        rescue StopIteration
          nil
        rescue ::CSV::MalformedCSVError => e
          raise Error, e.message
        rescue Conversion::Failure => e
          raise e.cause
        end
      end

      # Returns the row as a hash keyed by the header line's `names`, raising when a field would be left out.
      def build_record(row, names:)
        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > names.size

        record = row.to_h
        return record if record.size == row.size

        repeated = names.tally.find { |_, count| count > 1 }.first
        named = repeated.nil? ? "line has more than one empty name" : "names #{repeated.inspect} more than once"
        raise Error, "the header #{named}; read with headers: false to keep every field"
      end
    end
    private_constant :Input
  end
end
