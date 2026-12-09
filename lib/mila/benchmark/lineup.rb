require "delegate"

module Mila
  module Benchmark
    # Lineup is what the block of Benchmark.compare_ips receives: a reporter that names unnamed trials.
    #
    # ```
    # Mila::Benchmark.compare_ips do |x|
    #   x.class # => Mila::Benchmark::Lineup
    # end
    # ```
    #
    class Lineup < SimpleDelegator
      # Wraps a reporter of the benchmark or benchmark-ips gem.
      #
      # ```
      # ::Benchmark.bm do |reporter|
      #   Mila::Benchmark::Lineup.new(reporter).report { (1..1_000).sum }
      # end
      # #           user     system      total        real
      # # trial 1  0.000012   0.000000   0.000012 (  0.000008)
      # ```
      def initialize(reporter)
        super
        @count = 1
      end

      # Reports the block as a trial, named "trial N" when no name is given.
      #
      # ```
      # Mila::Benchmark.compare_ips do |x|
      #   x.report("sum") { (1..1_000).sum }
      #   x.report { (1..1_000).reduce(:+) }
      # end
      # # Comparison:
      # #       sum:  3698292.0 i/s
      # #   trial 2:    14391.3 i/s - 256.98x  slower
      # ```
      def report(name = "trial #{@count}", &)
        __getobj__.report(name, &).tap { @count += 1 }
      end
    end
  end
end
