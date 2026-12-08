require_relative "../../test_helper"

module Mila
  module Benchmark
    class ReporterProxyTest < ::Minitest::Test
      include Support::Rescue

      class Stopwatch
        attr_reader :names

        def initialize
          @names = []
        end

        def report(name)
          @names << name
          yield
        end
      end

      def reporter
        @reporter ||= Stopwatch.new
      end

      def results
        @results ||= []
      end

      def subject
        @subject ||= ReporterProxy.new(reporter, results:)
      end

      def test_report_passes_the_name_on
        subject.report("named") { 1 }

        assert_equal ["named"], reporter.names
      end

      def test_report_numbers_unnamed_trials
        subject.report { 1 }
        subject.report { 2 }

        assert_equal ["trial 1", "trial 2"], reporter.names
      end

      def test_report_collects_the_results
        subject.report { 1 }
        subject.report { 2 }

        assert_equal [1, 2], results
      end

      def test_report_returns_what_the_reporter_returns
        assert_equal(1, subject.report { 1 })
      end

      def test_report_without_results
        assert_equal(1, ReporterProxy.new(reporter).report { 1 })
      end

      def test_report_keeps_the_frames_of_other_libraries
        error = RuntimeError.new("boom").tap { it.set_backtrace(["/app/lib/milady/song.rb"]) }
        error_from { subject.report { raise error } }

        assert_equal ["/app/lib/milady/song.rb"], error.backtrace
      end

      def test_r_is_report
        assert_equal subject.method(:report), subject.method(:r)
      end

      def test_report_reraises_errors
        assert_raises(ZeroDivisionError) { subject.report { 1 / 0 } }
      end

      def test_report_removes_itself_from_the_backtrace
        error = error_from { subject.report { 1 / 0 } }

        assert_empty error.backtrace.grep(%r{lib/mila})
      end

      def test_delegates_to_the_reporter
        assert_same reporter.names, subject.names
      end
    end
  end
end
