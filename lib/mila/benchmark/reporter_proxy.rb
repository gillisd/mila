require "delegate"

module Mila
  module Benchmark
    # ReporterProxy is what the blocks of Benchmark.compare and Benchmark.compare_ips receive.
    #
    # ```
    # Mila::Benchmark.compare do |x|
    #   x.class # => Mila::Benchmark::ReporterProxy
    # end
    # ```
    #
    class ReporterProxy < SimpleDelegator
      OWN_FRAMES = %r{\A#{Regexp.escape(File.expand_path("..", __dir__))}/benchmark(/reporter_proxy)?\.rb:}

      # Wraps a reporter of the benchmark or benchmark-ips gem.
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
      def initialize(obj, results: nil)
        super(obj)
        @count = 1
        @results = results
      end

      # Reports the block as a trial.
      #
      # ```
      # Mila::Benchmark.compare do |x|
      #   x.report("sum") { (1..1_000).sum }
      #   x.report { (1..10).reduce(:*) }
      #   x.report("one") { 1 }
      # end
      # # Benchmarking -e:1
      # #              user     system      total        real
      # # sum      0.000012   0.000000   0.000012 (  0.000008)
      # # trial 2  0.000009   0.000000   0.000009 (  0.000010)
      # # one      0.000003   0.000000   0.000003 (  0.000002)
      # ```
      def report(name = "trial #{@count}", &block)
        trial = @results ? -> { record(&block) } : block
        __getobj__.report(name, &trial).tap { @count += 1 }
      end

      private

      def record
        yield.tap { @results&.push(it) }
      rescue StandardError => e
        e.set_backtrace(e.backtrace.grep_v(OWN_FRAMES))
        raise
      end
    end
  end
end
