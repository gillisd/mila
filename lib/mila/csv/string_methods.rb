require "stringio"

module Mila
  module CSV
    # StringMethods read CSV records from a string, for `using Mila::CSV::Refinements` and
    # `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # "id,total\n1,20\n".each_csv_record.to_a # => [{id: "1", total: "20"}]
    # ```
    #
    module StringMethods
      # Yields each CSV record in the string and returns the string, or returns the records as an
      # `Enumerator::Lazy`. Takes the options of Mila::CSV::Input.for.
      #
      # ```
      # "id,total\n1,20\n".each_csv_record.to_a                    # => [{id: "1", total: "20"}]
      # "1,20\n".each_csv_record(headers: [:id, :total]).to_a     # => [{id: "1", total: "20"}]
      # "a\n1\n".each_csv_record(converters: :numeric).first[:a] # => 1
      # ```
      def each_csv_record(headers: true, **options, &block)
        text = self
        input = Input.for(::StringIO.new(text), headers:, **options)
        records = Enumerator.new { |yielder| input.with(io: ::StringIO.new(text)).each_record { yielder << it } }.lazy
        return records unless block

        records.each(&block)
        self
      end
    end
  end
end
