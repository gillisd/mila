require_relative "../../test_helper"

module Mila
  module Benchmark
    class LedgerTest < ::Minitest::Test
      parallelize_me!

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

      def subject
        @subject ||= Ledger.new(reporter)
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

      def test_report_keeps_the_results
        subject.report { 1 }
        subject.report { 2 }

        assert_equal [1, 2], subject.results
      end

      def test_report_returns_what_the_reporter_returns
        assert_equal(1, subject.report { 1 })
      end

      def test_report_keeps_the_frames_of_other_libraries
        error = RuntimeError.new("boom").tap { it.set_backtrace(["/app/lib/milady/song.rb"]) }
        error_from { subject.report { raise error } }

        assert_equal ["/app/lib/milady/song.rb"], error.backtrace
      end

      def test_report_keeps_mila_frames_outside_the_benchmark
        error = error_from { subject.report { Mila::CSV::Document.for([1, { a: 1 }]).to_s } }

        assert(error.backtrace.any? { it.include?("lib/mila/csv/document.rb") })
      end

      def test_report_reraises_errors
        assert_raises(ZeroDivisionError) { subject.report { 1 / 0 } }
      end

      def test_report_removes_itself_from_the_backtrace
        error = error_from { subject.report { 1 / 0 } }
        mila_frames = error.backtrace.grep(%r{lib/mila})

        assert_empty mila_frames
      end

      def test_delegates_to_the_reporter
        assert_same reporter.names, subject.names
      end
    end
  end
end
