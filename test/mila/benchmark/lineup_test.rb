require_relative "../../test_helper"

module Mila
  module Benchmark
    class LineupTest < ::Minitest::Test
      parallelize_me!

      class Stopwatch
        attr_reader :names, :blocks

        def initialize
          @names = []
          @blocks = []
        end

        def report(name, &block)
          @names << name
          @blocks << block
          yield
        end
      end

      def reporter
        @reporter ||= Stopwatch.new
      end

      def subject
        @subject ||= Lineup.new(reporter)
      end

      def test_report_numbers_unnamed_trials
        subject.report { 1 }
        subject.report("named") { 2 }
        subject.report { 3 }

        assert_equal ["trial 1", "named", "trial 3"], reporter.names
      end

      def test_report_hands_the_block_over_as_it_is
        block = proc { 1 }
        subject.report("named", &block)

        assert_same block, reporter.blocks.last
      end

      def test_report_returns_what_the_reporter_returns
        assert_equal(1, subject.report { 1 })
      end
    end
  end
end
