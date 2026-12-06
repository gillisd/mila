module Mila
  ##
  # Thin layer over the benchmark and benchmark-ips gems that announces where
  # a benchmark was started and hands back what the benchmarked code returned.
  module Benchmark
    extend self

    ##
    # Measures +block+. A block without parameters is timed once under +label+
    # and its result returned. A block taking a reporter may +report+ several
    # trials, and an Enumerator over the trial results is returned.
    def benchmark(label = "benchmark", &block)
      return measure(label, &block) if block.arity.zero?

      compare(&block)
    end

    ##
    # Compares the iterations per second of every trial that +block+ reports.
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
