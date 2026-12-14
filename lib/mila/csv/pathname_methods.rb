module Mila
  module CSV
    # PathnameMethods read CSV records from the file at a path, for `using Mila::CSV::Refinements` and
    # `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # Pathname("orders.csv").each_csv_record.first # => {id: "1", total: "20"}
    # ```
    #
    module PathnameMethods
      # Yields each CSV record in the file and returns the path, or returns the records as an
      # `Enumerator::Lazy`. The file is opened only when records are read, and closed when reading stops,
      # even after only some of them. Takes the options of Mila::CSV::Input.for.
      #
      # ```
      # Pathname("orders.csv").each_csv_record.first(1)                # => [{id: "1", total: "20"}]
      # Pathname("orders.csv").each_csv_record { puts it[:total] }     # => #<Pathname:orders.csv>
      # Pathname("orders.csv").each_csv_record(headers: false).first  # => ["id", "total"]
      # ```
      def each_csv_record(headers: true, **options, &block)
        path = self
        input = Input.for(::StringIO.new, headers:, **options)
        records = Enumerator.new { |yielder| path.open { input.with(io: it).each_record { yielder << it } } }.lazy
        return records unless block

        records.each(&block)
        self
      end
    end
  end
end
