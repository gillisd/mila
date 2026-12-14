require "stringio"

module Mila
  module CSV
    # StringMethods read CSV records from a string, for `using Mila::CSV::Refinements` and
    # `require "mila/core_ext/csv"`.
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
        records = Input.for(::StringIO.new(self), headers:, **options).each_record(&block)
        block ? self : records
      end
    end
  end
end
