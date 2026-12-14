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
      # Returns the records of `source`, a String, an IO or a Pathname, as an `Enumerator::Lazy` that reads it
      # anew each time, for #each_csv_record.
      def self.read_records(source, **options) # :nodoc:
        options = { headers: true, **options }
        options = { header_converters: :symbol, **options } if options[:headers] == true
        rows = Enumerator.new do
          source.is_a?(::Pathname) ? ::CSV.foreach(source, **options, &it) : ::CSV.new(source, **options).each(&it)
        end.lazy
        options[:headers] ? rows.map { build_record(it) } : rows
      end

      # Returns the row as a hash, raising when a repeated header name would leave a field out.
      def self.build_record(row) # :nodoc:
        record = row.to_h
        return record if record.size == row.size

        repeated = row.headers.tally.find { |_, count| count > 1 }.first
        raise Error, "the header names #{repeated.inspect} more than once; read with headers: false to keep every field"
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
