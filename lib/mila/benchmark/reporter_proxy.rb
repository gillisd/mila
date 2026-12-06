module Mila
  module Benchmark
    ##
    # Wraps a benchmark reporter so that trials can be reported without a name,
    # their results are collected, and failures point at the caller's code.
    class ReporterProxy < SimpleDelegator
      def initialize(obj, results: [])
        super(obj)
        @count = 1
        @results = results
      end

      ##
      # Reports the trial in +block+ under +name+.
      def report(name = "trial #{@count}", &)
        __getobj__.report(name) { record(&) }
        @count += 1
      end

      alias r report

      private

      def record
        yield.tap { @results << it }
      rescue StandardError => e
        e.set_backtrace(e.backtrace.grep_v(%r{lib/mila}))
        raise
      end
    end
  end
end
