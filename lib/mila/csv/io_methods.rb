module Mila
  module CSV
    # IOMethods read CSV records from an IO or a StringIO, for `using Mila::CSV::Refinements` and
    # `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # $stdin.each_csv_record.select { it[:total].to_i > 10 }.write_csv($stdout)
    # ```
    #
    module IOMethods
      # Yields each CSV record read from the IO and returns the IO, or returns the records as an
      # `Enumerator::Lazy` that reads a line only when the next record is asked for. Takes the options of
      # Mila::CSV::Input.for.
      #
      # ```
      # StringIO.new("id,total\n1,20\n").each_csv_record.to_a                 # => [{id: "1", total: "20"}]
      # StringIO.new("id,total\n1,20\n").each_csv_record(headers: false).to_a # => [["id", "total"], ["1", "20"]]
      # $stdin.each_csv_record.map { it.merge(seen: true) }.write_csv($stdout)
      # ```
      def each_csv_record(headers: true, **options, &block)
        records = Input.for(self, headers:, **options).each_record(&block)
        block ? self : records
      end
    end
  end
end
