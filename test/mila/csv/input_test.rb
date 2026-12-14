require_relative "../../test_helper"

module Mila
  module CSV
    class InputTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Refinements

      def test_reads_records
        assert_equal [{ id: "1", total: "20" }], "id,total\n1,20\n".each_csv_record.to_a
      end

      def test_returns_lazy
        assert_kind_of Enumerator::Lazy, "id\n1\n".each_csv_record
      end

      def test_yields_to_a_block
        records = []
        "id\n1\n2\n".each_csv_record { records << it }

        assert_equal [{ id: "1" }, { id: "2" }], records
      end

      def test_without_headers
        assert_equal [["id"], ["1"]], "id\n1\n".each_csv_record(headers: false).to_a
      end

      def test_given_headers
        assert_equal [{ a: "1" }], "1\n".each_csv_record(headers: [:a]).to_a
      end

      def test_tsv
        assert_equal [{ a: "1", b: "2" }], "a\tb\n1\t2\n".each_tsv_record.to_a
      end

      def test_converters
        assert_equal [{ a: 1 }], "a\n1\n".each_csv_record(converters: :numeric).to_a
      end

      def test_quote_char
        assert_equal [{ a: "x,y" }], "a\n'x,y'\n".each_csv_record(quote_char: "'").to_a
      end

      def test_short_row_fills_nil
        assert_equal [{ a: "1", b: nil }], "a,b\n1\n".each_csv_record.to_a
      end

      def test_blank_lines_skipped
        assert_equal [{ a: "1", b: "2" }], "a,b\n\n1,2\n".each_csv_record.to_a
      end

      def test_single_column_blank_line_is_a_nil_value
        assert_equal [{ a: nil }, { a: "1" }], "a\n\n1\n".each_csv_record.to_a
      end

      def test_empty_input
        assert_equal [], "".each_csv_record.to_a
      end

      def test_header_names_kept_exactly
        assert_equal [{ "Order ID": "1" }], "Order ID\n1\n".each_csv_record.to_a
      end

      def test_crlf
        assert_equal [{ id: "1", total: "20" }], "id,total\r\n1,20\r\n".each_csv_record.to_a
      end

      def test_bom
        assert_equal [{ id: "1" }], "#{0xFEFF.chr(Encoding::UTF_8)}id\n1\n".each_csv_record.to_a
      end

      def test_multiline_field
        assert_equal [{ a: "x\ny", b: "2" }], "a,b\n\"x\ny\",2\n".each_csv_record.to_a
      end

      def test_multiline_field_keeps_a_blank_line
        assert_equal [{ a: "x\n\ny" }], "a\n\"x\n\ny\"\n".each_csv_record.to_a
      end

      def test_stringio
        assert_equal [{ a: "1" }], StringIO.new("a\n1\n").each_csv_record.to_a
      end

      def test_long_row_raises
        assert_equal "row 2 has 3 fields but the headers name 2 columns",
                     error_from { "a,b\n1,2,3\n".each_csv_record.to_a }.message
      end

      def test_duplicate_header_raises
        assert_equal "header names :a twice", error_from { "a,a\n1,2\n".each_csv_record.to_a }.message
      end

      def test_tsv_rejects_col_sep
        assert_raises(ArgumentError) { "a\n".each_tsv_record(col_sep: ",") }
      end

      def test_rejects_headers_that_are_not_names
        assert_raises(ArgumentError) { "1\n".each_csv_record(headers: [1]) }
      end

      def test_long_row_with_given_headers_raises
        assert_equal "row 1 has 3 fields but the headers name 1 column",
                     error_from { "1,2,3\n".each_csv_record(headers: [:a]).to_a }.message
      end

      def test_binary_input_with_a_bom
        assert_equal [{ id: "1" }], "#{[0xEF, 0xBB, 0xBF].pack("C*")}id\n1\n".b.each_csv_record.to_a
      end

      def test_binary_input_with_a_non_ascii_header
        assert_equal ["1"], "caf\xC3\xA9\n1\n".b.each_csv_record.first.values
      end

      def test_unclosed_quote_raises_with_its_row
        assert_equal "row 4 is malformed: Unclosed quoted field",
                     error_from { "a\n1\n2\n\"x\n3\n".each_csv_record.to_a }.message
      end

      def test_illegal_quoting_raises_a_mila_error
        assert_kind_of(Error, error_from { "a\n1\n2\nx\"y\n".each_csv_record.to_a })
      end

      def test_invalid_byte_sequence_raises_a_mila_error
        invalid = "a\n#{0xFF.chr}\n".force_encoding(Encoding::UTF_8)

        assert_kind_of(Error, error_from { invalid.each_csv_record.to_a })
      end

      def test_bare_carriage_returns
        assert_equal [{ a: "1", b: "2" }], "a,b\r1,2\r".each_csv_record.to_a
      end

      def test_skip_lines
        assert_equal [{ a: "1", b: "2" }], "a,b\n#c\n1,2\n".each_csv_record(skip_lines: /\A#/).to_a
      end

      def test_skip_lines_before_the_header
        assert_equal [{ a: "1" }], "#c\na\n1\n".each_csv_record(skip_lines: /\A#/).to_a
      end

      def test_liberal_parsing
        assert_equal 2, "a,b\n5\" pipe,2\n3,4\n".each_csv_record(liberal_parsing: true).count
      end

      def test_row_sep
        assert_equal [{ a: "1" }], "a;1;".each_csv_record(row_sep: ";").to_a
      end

      def test_header_converters
        assert_equal [{ id: "1" }], "ID\n1\n".each_csv_record(header_converters: :downcase).to_a
      end

      def test_string_records_read_again
        records = "a\n1\n".each_csv_record
        records.to_a

        assert_equal [{ a: "1" }], records.to_a
      end

      def test_path_rejects_headers_before_reading
        assert_raises(ArgumentError) { Pathname("/nonexistent.csv").each_csv_record(headers: [1]) }
      end

      def test_duplicate_given_headers_raise
        assert_raises(ArgumentError) { "1,2\n".each_csv_record(headers: [:a, :a]) }
      end
    end
  end
end
