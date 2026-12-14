require_relative "../../test_helper"

module Mila
  module CSV
    class InputFileTest < ::Minitest::Test
      using Refinements

      def path
        @path ||= Pathname(Dir.mktmpdir) / "orders.csv"
      end

      def teardown
        FileUtils.rm_rf(path.dirname)
      end

      def open_files
        Pathname("/proc/self/fd").children.size
      end

      def test_reads_a_file
        path.write("id\n1\n")

        assert_equal [{ id: "1" }], path.each_csv_record.to_a
      end

      def test_partial_read_closes_the_file
        path.write("id\n1\n2\n")
        before = open_files
        path.each_csv_record.first(1)

        assert_equal before, open_files
      end
    end
  end
end
