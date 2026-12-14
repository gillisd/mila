module Mila
  module CSV
    # TSVMethods read tab separated records from anything that reads CSV records with `each_csv_record`, for
    # `using Mila::CSV::Refinements` and `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # "id\ttotal\n1\t20\n".each_tsv_record.to_a # => [{id: "1", total: "20"}]
    # ```
    #
    module TSVMethods
      # Reads tab separated records as `each_csv_record` reads CSV records, taking any other option.
      #
      # ```
      # "id\ttotal\n1\t20\n".each_tsv_record.to_a       # => [{id: "1", total: "20"}]
      # $stdin.each_tsv_record.map { it[:id] }.to_a
      # "a\n".each_tsv_record(col_sep: ",")             # => raises ArgumentError
      # ```
      def each_tsv_record(headers: true, **options, &)
        if options.key?(:col_sep)
          raise ArgumentError,
                "each_tsv_record reads tab separated columns; call each_csv_record(col_sep: " \
                "#{options[:col_sep].inspect}) instead"
        end

        each_csv_record(headers:, **options, col_sep: "\t", &)
      end
    end
  end
end
