module Mila
  module CSV
    ##
    # CSV conversions for anything enumerable.
    module EnumerableMethods
      def write_csv(io, headers: true, **options)
        to_csv_stream(headers:, **options)
          .write(io)
      end

      def to_csv(headers: true, **options)
        to_csv_stream(headers:, **options)
          .to_s
      end

      def to_tsv(headers: true, **options)
        to_csv_stream(headers:, **options)
          .with_delim("\t")
          .to_s
      end

      def to_csv_table(headers: true, **options)
        to_csv_stream(headers:, **options)
          .to_table
      end

      def to_csv_stream(headers: true, **options)
        Sink.for(self, headers:, **options)
      end
    end
  end
end
