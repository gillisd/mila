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
      # Yields each record and returns the receiver, or returns the records as an `Enumerator::Lazy`, which
      # reads a String or Pathname anew each time and an IO from where it stands. With the default
      # `headers: true`, a record is a hash keyed by the header line's names as symbols; with `headers: false`,
      # an array of fields. Takes any option of `CSV.new`. A row with fewer fields than the header has nil for the
      # rest; one with more raises. Blank lines are skipped; `skip_blanks: false` keeps them.
      #
      # ```
      # "id,total\n1,20\n".each_csv_record.to_a                 # => [{id: "1", total: "20"}]
      # "Order ID\n1\n".each_csv_record.to_a                    # => [{order_id: "1"}]
      # "id,total\n1,20\n".each_csv_record(headers: false).to_a # => [["id", "total"], ["1", "20"]]
      # "id,total\n1\n".each_csv_record.to_a                    # => [{id: "1", total: nil}]
      # "a\n1\n".each_csv_record(converters: :numeric).first    # => {a: 1}
      # Pathname("orders.csv").each_csv_record.first            # => {id: "1", total: "20"}
      #
      # "a\n1,2\n".each_csv_record.to_a
      # # => raises Mila::CSV::Error, "row [\"1\", \"2\"] has more fields than there are headers"
      # ```
      def each_csv_record(**options, &block)
        records = Input.new(self, **options).lazy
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
