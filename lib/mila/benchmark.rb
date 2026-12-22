require "benchmark"

module Mila
  # Benchmark times blocks of code and hands back what they returned.
  #
  # ```
  # Mila::Benchmark.benchmark("sum") { (1..1_000).sum } # => 500500
  # ```
  #
  module Benchmark
    extend self

    IpsConfiguration = Data.define(:time, :warmup, :quiet) do
      def initialize(time: 5, warmup: 2, quiet: false)
        super
      end
    end
    private_constant :IpsConfiguration

    # Times the block, prints the label with the measurement and returns the result of the block.
    #
    # ```
    # Mila::Benchmark.benchmark("sum") { (1..1_000).sum } # => 500500
    # # sum  0.000013   0.000000   0.000013 (  0.000010)
    # ```
    def benchmark(label = "benchmark")
      result = nil
      measurement = ::Benchmark.measure(label) { result = yield }
      formatted_measurement = measurement.format("%n#{::Benchmark::FORMAT}")
      puts formatted_measurement
      result
    end

    # Times every reported trial side by side and returns what the trials returned.
    #
    # ```
    # Mila::Benchmark.compare do |x|
    #   x.report("sum") { (1..1_000).sum }
    #   x.report { (1..10).reduce(:*) }
    # end # => [500500, 3628800]
    # # Benchmarking -e:1
    # #              user     system      total        real
    # # sum      0.000012   0.000000   0.000012 (  0.000008)
    # # trial 2  0.000009   0.000000   0.000009 (  0.000010)
    # ```
    def compare(&block)
      header = build_header(block)
      puts header
      report = ::Benchmark::Report.new(1, ::Benchmark::FORMAT)
      ledger = Ledger.new(report).tap { yield it }
      print_report(report)
      ledger.results
    end

    # Prints a comparison of the iterations per second of every reported trial.
    #
    # ```
    # Mila::Benchmark.compare_ips do |x|
    #   x.report("sum") { (1..1_000).sum }
    #   x.report("reduce") { (1..1_000).reduce(:+) }
    # end
    # # Comparison:
    # #    sum:  3698292.0 i/s
    # # reduce:    14391.3 i/s - 256.98x  slower
    #
    # Mila::Benchmark.compare_ips(name: "sums", time: 1, warmup: 0.5, quiet: true) do |x|
    #   x.report("sum") { (1..1_000).sum }
    # end
    # ```
    def compare_ips(name: "", **options, &block)
      configuration = IpsConfiguration.new(**options)
      header = build_header(block)
      puts header
      puts "Benchmarking #{name}" unless name.empty?
      require "benchmark/ips"
      ::Benchmark.ips(configuration.to_h) do
        yield Lineup.new(it)
        it.compare!
      end
    end

    private

    def print_report(report)
      print "#{" " * report.width}#{::Benchmark::CAPTION}"
      report.list.each do
        label = it.label.to_s.ljust(report.width)
        measurement = it.format(::Benchmark::FORMAT)
        print label, measurement
      end
    end

    def build_header(block)
      block.source_location => [file, line, *]
      "Benchmarking #{file}:#{line}"
    end
  end
end
