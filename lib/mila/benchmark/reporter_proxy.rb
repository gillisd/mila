module Mila
  module Benchmark
    # ReporterProxy is what the blocks of Benchmark.benchmark and Benchmark.ips receive.
    #
    # ```
    # Mila::Benchmark.benchmark do |x|
    #   x.class # => Mila::Benchmark::ReporterProxy
    # end
    # ```
    #
    class ReporterProxy < SimpleDelegator
      # Wraps a reporter of the benchmark or benchmark-ips gem. The result of every trial
      # is appended to `results`.
      #
      # ```
      # results = []
      #
      # ::Benchmark.bm do |reporter|
      #   proxy = Mila::Benchmark::ReporterProxy.new(reporter, results:)
      #   proxy.report("sum") { (1..1_000).sum }
      # end
      #
      # results # => [500500]
      # ```
      def initialize(obj, results: [])
        super(obj)
        @count = 1
        @results = results
      end

      # Reports the block as a trial. A trial without a name is numbered.
      #
      # ```
      # Mila::Benchmark.benchmark do |x|
      #   x.report("sum") { (1..1_000).sum }
      #   x.report { (1..10).reduce(:*) }
      #   x.r("one") { 1 }
      # end
      # #              user     system      total        real
      # # sum      0.000012   0.000000   0.000012 (  0.000008)
      # # trial 2  0.000009   0.000000   0.000009 (  0.000010)
      # # one      0.000003   0.000000   0.000003 (  0.000002)
      # ```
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
