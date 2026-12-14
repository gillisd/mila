require_relative "../../test_helper"

module Mila
  module CSV
    class InputStreamTest < ::Minitest::Test
      parallelize_me!

      using Refinements

      def test_live_pipe_yields_before_the_writer_closes
        reader, writer = IO.pipe
        writer.write("id,total\n1,20\n")

        assert_equal [{ id: "1", total: "20" }], Timeout.timeout(2) { reader.each_csv_record.first(1) }
      ensure
        writer&.close
        reader&.close
      end
    end
  end
end
