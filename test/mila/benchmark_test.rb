require_relative "../test_helper"

module Mila
  class BenchmarkTest < ::Minitest::Test
    def test_benchmark_returns_the_block_result
      result = nil
      capture_io { result = Benchmark.benchmark { 1 + 1 } }

      assert_equal 2, result
    end

    def test_benchmark_prints_the_measurement
      out, = capture_io { Benchmark.benchmark("sum") { 1 + 1 } }

      assert_match(/\(\s*\d+\.\d+\)/, out)
    end

    def test_benchmark_with_reporter_returns_an_enumerator
      result = nil
      capture_io { result = Benchmark.benchmark { it.report { 5 } } }

      assert_instance_of Enumerator, result
    end

    def test_benchmark_with_reporter_enumerates_the_trial_results
      result = nil
      capture_io do
        result = Benchmark.benchmark do
          it.report { 5 }
          it.report { 6 }
        end
      end

      assert_equal [5, 6], result.to_a
    end

    def test_benchmark_with_reporter_prints_where_it_started
      out, = capture_io { Benchmark.benchmark { it.report { 5 } } }

      assert_includes out, "Benchmarking #{__FILE__}:#{__LINE__ - 2}"
    end

    def test_benchmark_with_reporter_names_unnamed_trials
      out, = capture_io { Benchmark.benchmark { it.report { 5 } } }

      assert_includes out, "trial 1"
    end

    def test_ips_prints_where_it_started
      out, = capture_io { run_ips }

      assert_includes out, "Benchmarking #{__FILE__}"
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
      Benchmark.ips(name:, time: 0.01, warmup: 0.01, quiet: true) do
        it.report("sum") { 1 + 1 }
        it.report("product") { 2 * 2 }
      end
    end
  end
end
