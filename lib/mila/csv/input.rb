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

        HeaderOption.verify(headers)
        if headers.is_a?(Array) && headers.map(&:to_sym).uniq.size < headers.size
          raise ArgumentError, "headers must name each column once, not #{headers.inspect}"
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
      # # => raises Mila::CSV::Error, "row 2 has 3 fields but the headers name 2 columns"
      # Mila::CSV::Input.for(StringIO.new("a,a\n1,2\n")).each_record.to_a
      # # => raises Mila::CSV::Error, "header names :a twice"
      # ```
      def each_record(&block)
        return enum_for(__method__).lazy unless block

        csv = ::CSV.new(LineStream.new(io), **options.except(:header_converters))
        names = given_names
        while (fields = shift(csv))
          next names = read_names(fields) if names.nil?
          next if blank_skipped?(fields, names:)

          yield build_record(fields, names:, row: csv.lineno)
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

      def blank_skipped?(fields, names:)
        fields.empty? && !(names && names.size == 1)
      end

      def shift(csv)
        csv.shift
      rescue ::CSV::MalformedCSVError => e
        raise Error, "row #{e.line_number} is malformed: #{e.message.sub(/ in line \d+\.\z/, "")}"
      rescue ArgumentError, EncodingError => e
        raise Error, "row #{csv.lineno + 1} is malformed: #{e.message}"
      end

      def read_names(fields)
        return nil if fields.empty?

        names = fields.map { convert_header(it).to_s.to_sym }
        repeated, count = names.tally.find { |_, count| count > 1 }
        return names unless repeated

        raise Error, "header names #{repeated.inspect} #{count == 2 ? "twice" : "#{count} times"}"
      end

      def convert_header(field)
        Array(options[:header_converters]).reduce(field) do |value, converter|
          (converter.is_a?(Proc) ? converter : ::CSV::HeaderConverters.fetch(converter)).call(value)
        end
      end

      def build_record(fields, names:, row:)
        return fields unless names

        if fields.size > names.size
          columns = names.size == 1 ? "column" : "columns"
          raise Error, "row #{row} has #{fields.size} fields but the headers name #{names.size} #{columns}"
        end

        names.zip(fields).to_h
      end
    end
  end
end
