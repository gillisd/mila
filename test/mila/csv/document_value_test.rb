require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentValueTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_set_of_values_writes_one_line
        values = Set[1, 2]

        assert_equal "1,2\n", values.to_csv
      end

      def test_range_writes_one_line
        assert_equal "1,2,3\n", (1..3).to_csv
      end

      def test_values_take_options
        line = Set[1, 2].to_csv(col_sep: ";")

        assert_equal "1;2\n", line
      end

      def test_values_write_tsv
        values = Set[1, 2]

        assert_equal "1\t2\n", values.to_tsv
      end

      def test_lazy_values_write_one_line
        assert_equal "1,2\n", [1, 2].lazy.to_csv
      end

      def test_nil_values_write_empty_fields
        assert_equal ",\n", [nil, nil].to_csv
      end

      def test_values_write_to_an_io
        io = StringIO.new
        Set[1, 2].write_csv(io)

        assert_equal "1,2\n", io.string
      end

      def test_record_after_a_value_raises
        assert_equal "item {a: 1} is a record, but the first item, nil, is a value",
                     error_from { [nil, { a: 1 }].to_csv }.message
      end

      def test_value_after_a_record_raises
        assert_equal "item nil is a value, but the first item, {a: 1}, is a record",
                     error_from { [{ a: 1 }, nil].to_csv }.message
      end

      def test_values_reject_given_headers
        assert_equal "headers name columns, but the first item, 1, is a value",
                     error_from { [1, 2].to_csv(headers: [:a, :b]) }.message
      end

      def test_values_have_no_table
        assert_equal "the first item, 1, is a value, so there are no columns to make a table from",
                     error_from { [1, 2].to_csv_table }.message
      end

      def test_values_have_no_column_names
        assert_equal [], [1, 2].to_csv_document.column_names
      end

      def test_set_in_a_line_of_values_is_json
        assert_equal "1,[2]\n", [1, Set[2]].to_csv
      end
    end
  end
end
