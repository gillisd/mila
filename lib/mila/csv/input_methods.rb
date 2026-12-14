require "csv"

module Mila
  module CSV
    # InputMethods read CSV records from a String, an IO or a Pathname with Ruby's `CSV`, for
    # `using Mila::CSV::Refinements` and `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # "id,total\n1,20\n".each_csv_record.to_a # => [{id: "1", total: "20"}]
    # $stdin.each_csv_record.select { it[:total].to_i > 10 }.write_csv($stdout)
    # ```
    #
    module InputMethods
      # Yields each record and returns the receiver, or returns the records as an `Enumerator::Lazy`. A record is
      # a hash keyed by the header line's names as symbols, or an array of fields with `headers: false`. Takes any
      # option of `CSV.new`.
      #
      # ```
      # "id,total\n1,20\n".each_csv_record.to_a                 # => [{id: "1", total: "20"}]
      # "Order ID\n1\n".each_csv_record.to_a                    # => [{order_id: "1"}]
      # "id,total\n1,20\n".each_csv_record(headers: false).to_a # => [["id", "total"], ["1", "20"]]
      # "a\n1\n".each_csv_record(converters: :numeric).first    # => {a: 1}
      # Pathname("orders.csv").each_csv_record.first           # => {id: "1", total: "20"}
      # ```
      def each_csv_record(**options, &block)
        options = { headers: true, **options }
        options = { header_converters: :symbol, **options } if options[:headers] == true
        rows = read_csv_rows(options).lazy
        records = options[:headers] ? rows.map(&:to_h) : rows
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
        each_csv_record(**options, col_sep: "\t", &)
      end

      private

      def read_csv_rows(options)
        return ::CSV.foreach(self, **options) if is_a?(::Pathname)

        Enumerator.new { ::CSV.new(self, **options).each(&it) }
      end
    end
  end
end
