require "open3"
require_relative "../test_helper"

module Mila
  class BenchmarkTest < ::Minitest::Test
    parallelize_me!

    HEADER_AND_COLUMNS = /\ABenchmarking .+:\d+\n\s+user/

    def test_benchmark_returns_the_block_result
      result = nil
      capture_io { result = Benchmark.benchmark { 1 + 1 } }

      assert_equal 2, result
    end

    def test_benchmark_prints_the_measurement
      out, = capture_io { Benchmark.benchmark("sum") { 1 + 1 } }

      assert_match(/\(\s*\d+\.\d+\)/, out)
    end

    def test_benchmark_prints_its_label
      assert_output(/^sum\s/) { Benchmark.benchmark("sum") { 1 } }
    end

    def test_compare_prints_the_header_on_its_own_line
      assert_output(HEADER_AND_COLUMNS) { Benchmark.compare { it.report("a") { 1 } } }
    end

    def test_compare_prints_no_ruby_warnings
      script = 'Mila::Benchmark.compare { it.report("a") { 1 } }'
      lib_dir = Testing.configuration.lib_dir.to_s
      _, warnings, = Open3.capture3(RbConfig.ruby, "-w", "-I", lib_dir, "-r", "mila", "-e", script)

      assert_empty warnings
    end

    def test_compare_prints_each_timing_once
      out, = capture_io { Benchmark.compare { it.report("a") { 1 } } }

      assert_equal 3, out.lines.count
    end

    def test_compare_returns_the_results
      results = nil
      capture_io do
        results = Benchmark.compare do
          it.report { 1 }
          it.report { 2 }
        end
      end

      assert_equal [1, 2], results
    end

    def test_compare_prints_where_it_started
      out, = capture_io { Benchmark.compare { it.report { 5 } } }

      assert_includes out, "Benchmarking #{__FILE__}:#{__LINE__ - 2}"
    end

    def test_compare_names_unnamed_trials
      out, = capture_io { Benchmark.compare { it.report { 5 } } }

      assert_includes out, "trial 1"
    end

    def test_ips_prints_where_it_started
      out, = capture_io { run_ips }

      assert_includes out, "Benchmarking #{__FILE__}:#{method(:run_ips).source_location.last + 1}"
    end

    def test_benchmark_prints_the_default_label
      out, = capture_io { Benchmark.benchmark { 1 } }

      assert_match(/\Abenchmark\s/, out)
    end

    def test_ips_prints_the_name
      out, = capture_io { run_ips(name: "sums") }

      assert_includes out, "Benchmarking sums"
    end

    def test_ips_skips_an_empty_name
      out, = capture_io { run_ips }

      refute_includes out, "Benchmarking \n"
    end

    def test_ips_compares_the_trials
      out, = capture_io { run_ips }

      assert_includes out, "Comparison:"
    end

    private

    def run_ips(name: "")
      Benchmark.compare_ips(name:, time: 0.01, warmup: 0.01, quiet: true) do
        it.report("sum") { 1 + 1 }
        it.report("product") { 2 * 2 }
      end
    end
  end
end
