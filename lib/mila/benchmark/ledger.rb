module Mila
  module Benchmark
    # Ledger is what the block of Benchmark.compare receives: a Lineup that also keeps what every trial
    # returned, and leaves its own frames out of the backtrace of a trial that raises.
    #
    # ```
    # Mila::Benchmark.compare do |x|
    #   x.class # => Mila::Benchmark::Ledger
    # end
    # ```
    #
    class Ledger < Lineup
      OWN_FRAMES = %r{\A#{Regexp.escape(__dir__.to_s)}(/lineup|/ledger)?\.rb:}
      private_constant :OWN_FRAMES

      # Returns what the trials returned, in the order they ran.
      #
      # ```
      # ledger = Mila::Benchmark::Ledger.new(::Benchmark::Report.new)
      # ledger.report("sum") { (1..1_000).sum }
      # ledger.results # => [500500]
      # ```
      attr_reader :results

      # Wraps a reporter of the benchmark gem with no results yet.
      #
      # ```
      # Mila::Benchmark::Ledger.new(::Benchmark::Report.new).results # => []
      # ```
      def initialize(reporter)
        super
        @results = []
      end

      # Reports the block as a trial and keeps what it returned.
      #
      # ```
      # Mila::Benchmark.compare do |x|
      #   x.report("sum") { (1..1_000).sum }
      #   x.report { (1..10).reduce(:*) }
      # end
      # # => [500500, 3628800]
      # ```
      def report(*, &)
        super { record(&) }
      end

      private

      def record
        begin
          yield.tap { @results.push(it) }
        rescue StandardError => e
          trial_frames = e.backtrace.grep_v(OWN_FRAMES)
          e.set_backtrace(trial_frames)
          raise
        end
      end
    end
  end
end
