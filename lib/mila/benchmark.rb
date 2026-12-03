module Mila
  module Benchmark
    extend self

    def benchmark(label = "benchmark", &block)
      param_count = block.arity

      return simple_benchmark(label, &block) if param_count.zero?

      reporter_benchmark(&block)
    end

    def ips(time = 5, warmup = 2, quiet = false, name: "", &block)
      puts build_header(block)
      puts "Benchmarking #{name}" unless name.empty?
      require "benchmark/ips"
      ::Benchmark.ips(time: time, warmup: warmup, quiet: quiet) do
        proxy = ReporterProxy.new(it)
        yield(proxy)
        it.compare!
      end
    end

    private

    def reporter_benchmark(&block)
      benchmark_results = nil
      enum = Enumerator.new do |y|
        benchmark_results = ::Benchmark.bm do
          proxy = ReporterProxy.new(it, yielder: y)
          yield(proxy)
        end
      end

      print build_header(block)
      enum.count # eager load the enum
      puts benchmark_results
      enum.rewind
      enum
    end

    def simple_benchmark(label, &)
      result = nil
      time = ::Benchmark.measure(label) do
        result = yield
      end
      puts time
      result
    end

    def build_header(block)
      source_location = block.binding.source_location
      file = source_location[0]
      line = source_location[1]
      "Benchmarking #{file}:#{line}"
    end
  end
end
