require_relative "../../test_helper"

module Mila
  module CSV
    class PipelineTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_filter_and_add_a_column
        out = StringIO.new
        StringIO.new("id,total\n1,20\n2,35\n3,5\n")
                .each_csv_record
                .select { it[:total].to_i > 10 }
                .map { it.merge(tax: it[:total].to_i / 10) }
                .write_csv(out)

        assert_equal "id,total,tax\n1,20,2\n2,35,3\n", out.string
      end

      def test_round_trip_is_unchanged
        text = "id,note\n1,\"a, b\"\n2,\n"
        out = StringIO.new
        text.each_csv_record.write_csv(out)

        assert_equal text, out.string
      end

      def test_write_csv_writes_each_row_before_reading_the_next
        out = StringIO.new
        source = Enumerator.new do
          it << { id: 1 }
          raise "stopped"
        end
        error_from { source.lazy.write_csv(out) }

        assert_equal "id\n1\n", out.string
      end

      def test_closed_pipe_raises_epipe
        begin
          reader, writer = IO.pipe
          reader.close

          assert_raises(Errno::EPIPE) { [{ id: 1 }].write_csv(writer) }
        ensure
          writer&.close
        end
      end
    end
  end
end
