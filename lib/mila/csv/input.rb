require "csv"

module Mila
  module CSV
    # Input is the records of a String, an IO or a Pathname, read through Ruby's `CSV` with any option of `CSV.new`.
    # A missing field is nil, as `CSV` reads it; a field with no name to go by raises.
    class Input # :nodoc:
      include Enumerable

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

      # Reads `source`, by default as hashes keyed by the header line's names as symbols.
      def initialize(source, **options)
        @source = source
        @options = { headers: true, skip_blanks: true, **options }
        @options = { header_converters: SYMBOL_HEADER, **@options } if @options[:headers] == true
      end

      # Yields each record. The caller's block and converters run here as they would under `CSV` itself.
      def each
        begin
          open_csv do |csv|
            csv.each { yield record_for(it, names: csv.headers) }
          end
        rescue ::CSV::MalformedCSVError => e
          raise Error, e.message
        end
        self
      end

      private

      # Yields a `CSV` reading the source, closing it afterwards when it opened a file.
      def open_csv(&)
        return ::CSV.open(@source, **@options, &) if @source.is_a?(::Pathname)

        yield ::CSV.new(@source, **@options)
      end

      # Returns the row as a hash keyed by the header's `names`, or as it is when there is no header.
      def record_for(row, names:)
        return row unless row.is_a?(::CSV::Row)
        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > names.size

        record = row.to_h
        return record if record.size == row.size

        repeated = names.tally.max_by(&:last).first
        raise Error, "the header #{names.inspect} repeats #{repeated.inspect}; " \
                     "read with headers: false to keep every field"
      end
    end
    private_constant :Input
  end
end
