require "csv"

module Mila
  module CSV
    # Input reads the records of a String, an IO or a Pathname through Ruby's `CSV`, with any option of `CSV.new`.
    class Input < Data.define(:source, :options) # :nodoc:
      # Everything but words, spaces and the dots inside a nested name.
      PUNCTUATION = /[^[:word:]\s.]|(?<![[:word:]])\.|\.(?![[:word:]])/
      SYMBOL_HEADER = lambda do
        name = it.encode(Encoding::UTF_8).downcase.gsub(PUNCTUATION, "").strip.gsub(/\s+/, "_")
        return name.to_sym unless name.empty?

        it.strip.empty? ? nil : it.strip.to_sym
      rescue EncodingError => e
        raise Error, "header #{it.inspect} cannot be read as a symbol: #{e.message}"
      end
      private_constant :PUNCTUATION, :SYMBOL_HEADER

      # Returns the input that reads `source`, by default as hashes keyed by the header line's names as symbols.
      def self.for(source, **options)
        options = { headers: true, **options }
        options = { skip_blanks: true, **options } if options[:headers]
        options = { header_converters: SYMBOL_HEADER, **options } if options[:headers] == true
        guarded_options = Callback.guard_options(options)
        new(source:, options: guarded_options)
      end

      def initialize(source:, options:)
        super
        verify_headers
      end

      # Yields each record, or returns an Enumerator of them.
      def each(&)
        return enum_for(:each) unless block_given?

        begin
          open_csv { read_records(it, &) }
        rescue ::CSV::MalformedCSVError => e
          raise Error, e.message
        rescue Callback::Failure => e
          raise e.cause, cause: e.cause.cause
        end
        self
      end

      private

      # Raises ArgumentError unless the given `headers` are text, at least one, none blank, each named once.
      def verify_headers
        return if options[:headers] in true | false
        return if named_once?(split_headers)

        raise ArgumentError, "headers must name each column once, not #{options[:headers].inspect}"
      end

      # Returns whether `names` are text, at least one, none blank, and none repeated.
      def named_once?(names)
        texts = names.map { it.to_s.strip if it in String | Symbol }
        texts.any? && texts.none? { it.nil? || it.empty? } && texts.uniq.size == texts.size
      end

      # Returns the given headers as names, splitting a String as one CSV line.
      def split_headers
        case options[:headers]
        in ::Array => names then names
        in ::String => line then parse_names(line)
        in other
          raise ArgumentError, "headers must be true, false, a String or an Array of Strings or Symbols, " \
                               "not #{other.inspect}"
        end
      end

      def parse_names(line)
        dialect = options.slice(:col_sep, :quote_char)
        begin
          names, *others = ::CSV.parse(line, **dialect)
        rescue ::CSV::MalformedCSVError => e
          raise ArgumentError, "headers must be one CSV line, not #{line.inspect}: #{e.message}"
        end
        raise ArgumentError, "headers must be one CSV line, not #{line.inspect}" if others.any?

        names.to_a
      end

      # Yields a `CSV` reading the source, closing it afterwards when it opened a file.
      def open_csv(&)
        return ::CSV.open(source, **options, &) if source.is_a?(::Pathname)

        yield ::CSV.new(source, **options)
      end

      # Yields each record of `csv`, guarding the block.
      def read_records(csv)
        csv.each do
          record = options[:headers] ? build_record(it, csv:) : it
          Callback.guard { yield record }
        end
      end

      # Returns the `row` that `csv` just read as a hash keyed by its header, raising when a field would be left out.
      def build_record(row, csv:)
        verify_width(row, csv:)
        record = row.to_h
        return record if record.size == row.size

        repeated = csv.headers.tally.find { |_, count| count > 1 }.first
        named = repeated.nil? ? "line has more than one empty name" : "names #{repeated.inspect} more than once"
        raise Error, "the header #{named}; read with headers: false to keep every field"
      end

      # Raises unless the row has one field for each header. `CSV` fills a short row up with nils, so only the text
      # of a row ending in nil tells whether that field was there.
      def verify_width(row, csv:)
        width = csv.headers.size
        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > width
        return if row.header_row? || !row[-1].nil?

        fields = split_fields(csv)
        return if [fields.size, 1].max == width

        raise Error, "row #{fields.inspect} has fewer fields than there are headers; " \
                     "read with headers: false to keep ragged rows"
      end

      # Returns the fields of the line `csv` just read, as written.
      def split_fields(csv)
        dialect = options.slice(:col_sep, :quote_char, :liberal_parsing, :strip)
        ::CSV.parse_line(csv.line, **dialect, row_sep: csv.row_sep).to_a
      end
    end
    private_constant :Input
  end
end
