require "csv"

module Mila
  module CSV
    # InputMethods read CSV records from a String, an IO or a Pathname with Ruby's `CSV`, for
    # `using Mila::Refinements::CSV` and `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::Refinements::CSV
    #
    # "id,total\n1,20\n".each_csv_record.to_a # => [{id: "1", total: "20"}]
    # $stdin.each_csv_record.select { it[:total].to_i > 10 }.write_csv($stdout)
    # ```
    #
    module InputMethods
      SYMBOL_HEADER = lambda do
        name = it.encode(Encoding::UTF_8).downcase.gsub(/[^[:word:]\s]/, "").strip.gsub(/\s+/, "_")
        return name.to_sym unless name.empty?

        it.strip.empty? ? nil : it.strip.to_sym
      rescue EncodingError => e
        raise Error, "header #{it.inspect} cannot be read as a symbol: #{e.message}"
      end
      private_constant :SYMBOL_HEADER

      # Returns the records of `source`, a String, an IO or a Pathname, as an `Enumerator::Lazy` that reads it
      # anew each time, for #each_csv_record.
      def self.read_records(source, **options) # :nodoc:
        options = { headers: true, **options }
        verify_headers(options[:headers], options:)
        options = { header_converters: SYMBOL_HEADER, **options } if options[:headers] == true
        Enumerator.new { read(source, options:, &it) }.lazy
      end

      # Yields each record of `source`.
      def self.read(source, options:) # :nodoc:
        open_csv(source, options:) do
          rows = it.each
          while (row = next_row(rows))
            yield options[:headers] ? build_record(row, names: it.headers) : row
          end
        end
      end

      # Returns the next of `rows`, or nil after the last, raising bad CSV as Mila::CSV::Error.
      def self.next_row(rows) # :nodoc:
        begin
          rows.next
        rescue StopIteration
          nil
        rescue ::CSV::MalformedCSVError => e
          raise Error, e.message
        end
      end

      # Raises ArgumentError unless the given `headers` name every column, each once.
      def self.verify_headers(headers, options:) # :nodoc:
        names = split_headers(headers, options:)
        return unless names.is_a?(Array)
        return if each_named_once?(names)

        raise ArgumentError, "headers must name each column once, not #{headers.inspect}"
      end

      # Returns whether `names` are text, none blank, and none repeated.
      def self.each_named_once?(names) # :nodoc:
        texts = names.map { it.to_s.strip if it in String | Symbol }
        texts.any? && texts.none? { it.nil? || it.empty? } && texts.uniq.size == texts.size
      end

      # Returns `headers` as names, splitting a String as one CSV line.
      def self.split_headers(headers, options:) # :nodoc:
        return headers unless headers.is_a?(::String)

        begin
          ::CSV.parse_line(headers, **options.slice(:col_sep, :quote_char)).to_a
        rescue ::CSV::MalformedCSVError => e
          raise ArgumentError, "headers must be one CSV line, not #{headers.inspect}: #{e.message}"
        end
      end

      # Yields a `CSV` reading `source`, closing it afterwards when it opened a file.
      def self.open_csv(source, options:, &) # :nodoc:
        return ::CSV.open(source, **options, &) if source.is_a?(::Pathname)

        yield ::CSV.new(source, **options)
      end

      # Returns the row as a hash keyed by the header line's `names`, raising when a field would be left out.
      def self.build_record(row, names:) # :nodoc:
        raise Error, "row #{row.fields.inspect} has more fields than there are headers" if row.size > names.size

        record = row.to_h
        return record if record.size == row.size

        repeated = names.tally.find { |_, count| count > 1 }.first
        named = repeated.nil? ? "line has more than one empty name" : "names #{repeated.inspect} more than once"
        raise Error, "the header #{named}; read with headers: false to keep every field"
      end

      # Yields each record and returns the receiver, or returns the records as an `Enumerator::Lazy`. With the
      # default `headers: true`, a record is a hash keyed by the header line's names as symbols; with
      # `headers: false`, an array of fields. Takes any option of `CSV.new`.
      #
      # ```
      # "id,total\n1,20\n".each_csv_record.to_a                 # => [{id: "1", total: "20"}]
      # "Order ID\n1\n".each_csv_record.to_a                    # => [{order_id: "1"}]
      # "id,total\n1,20\n".each_csv_record(headers: false).to_a # => [["id", "total"], ["1", "20"]]
      # "a\n1\n".each_csv_record(converters: :numeric).first    # => {a: 1}
      # Pathname("orders.csv").each_csv_record.first            # => {id: "1", total: "20"}
      # ```
      def each_csv_record(**options, &block)
        records = InputMethods.read_records(self, **options)
        return records unless block

        records.each(&block)
        self
      end

      # Reads tab separated records as #each_csv_record reads CSV records.
      #
      # ```
      # "id\ttotal\n1\t20\n".each_tsv_record.to_a # => [{id: "1", total: "20"}]
      # ```
      def each_tsv_record(**options, &)
        each_csv_record(col_sep: "\t", **options, &)
      end
    end
  end
end
