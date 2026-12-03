module Mila
  module Benchmark
    class ReporterProxy < SimpleDelegator
      def initialize(obj, yielder: nil)
        super(obj)
        @count = 1
        @yielder = yielder
      end

      def report(name = "trial #{@count}", &)
        __getobj__.report(name) do
          begin
            result = yield
            @yielder << result if @yielder
          rescue StandardError => e
            real_backtrace = e.backtrace.grep_v(%r{lib/mila})
            e.set_backtrace(real_backtrace)
            raise e
          end
        end
        @count += 1
      end

      alias r report
    end
  end
end
