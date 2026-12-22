require_relative "../../test_helper"

module Mila
  module CSV
    class InputFileTest < ::Minitest::Test
      using Mila::Refinements::CSV

      def path
        @path ||= Pathname(Dir.mktmpdir) / "orders.csv"
      end

      def teardown
        FileUtils.rm_rf(path.dirname)
      end

      def open_files
        ObjectSpace.each_object(::File).reject(&:closed?).select { it.path == path.to_s }
      end

      def test_reads_a_file
        path.write("id\n1\n")

        assert_equal [{ id: "1" }], path.each_csv_record.to_a
      end

      def test_reads_a_file_with_given_headers
        path.write("1,2\n")
        records = path.each_csv_record(headers: [:a, :b])

        assert_equal [{ a: "1", b: "2" }], records.to_a
      end

      def test_reads_a_file_again
        path.write("id\n1\n")
        records = path.each_csv_record
        records.to_a

        assert_equal [{ id: "1" }], records.to_a
      end

      def test_partial_read_closes_the_file
        path.write("id\n1\n2\n")
        path.each_csv_record.first(1)

        assert_empty open_files
      end
    end
  end
end
