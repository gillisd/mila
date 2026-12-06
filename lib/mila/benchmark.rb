module Mila
  # Benchmark times blocks of code and hands back what they returned.
  #
  # ```
  # Mila::Benchmark.benchmark("sum") { (1..1_000).sum } # => 500500
  # ```
  #
  module Benchmark
    extend self

    # Times the block, prints the measurement and returns the result of the block.
    #
    # ```
    # Mila::Benchmark.benchmark("sum") { (1..1_000).sum } # => 500500
    # ```
    #
    # A block that takes a parameter can report several trials. Their results are returned
    # as an Enumerator.
    #
    # ```
    # results = Mila::Benchmark.benchmark do |x|
    #   x.report("sum") { (1..1_000).sum }
    #   x.report("product") { (1..10).reduce(:*) }
    # end
    #
    # results.to_a # => [500500, 3628800]
    # ```
    def benchmark(label = "benchmark", &block)
      return measure(label, &block) if block.arity.zero?

      compare(&block)
    end

    # Prints a comparison of the iterations per second of every reported trial.
    #
    # ```
    # Mila::Benchmark.ips do |x|
    #   x.report("sum") { (1..1_000).sum }
    #   x.report("reduce") { (1..1_000).reduce(:+) }
    # end
    # # Comparison:
    # #    sum:  3698292.0 i/s
    # # reduce:    14391.3 i/s - 256.98x  slower
    # ```
    #
    # The `name` is printed above the comparison. `time` and `warmup` are the seconds spent
    # on each trial, and `quiet` leaves out the progress output.
    #
    # ```
    # Mila::Benchmark.ips(name: "sums", time: 1, warmup: 0.5, quiet: true) do |x|
    #   x.report("sum") { (1..1_000).sum }
    # end
    # ```
    def ips(name: "", time: 5, warmup: 2, quiet: false, &block)
      puts build_header(block)
      puts "Benchmarking #{name}" unless name.empty?
      require "benchmark/ips"
      ::Benchmark.ips(time:, warmup:, quiet:) do
        yield ReporterProxy.new(it)
        it.compare!
      end
    end

    private

    def compare(&block)
      results = []
      print build_header(block)
      puts(::Benchmark.bm { yield ReporterProxy.new(it, results:) })
      results.each
    end

    def measure(label)
      result = nil
      puts(::Benchmark.measure(label) { result = yield })
      result
    end

    def build_header(block)
      block.source_location => [file, line, *]
      "Benchmarking #{file}:#{line}"
    end
  end
end
