require_relative "../../test_helper"

module Mila
  module CSV
    class InputRowTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_short_row_raises
        assert_equal 'row ["1"] has fewer fields than there are headers; read with headers: false to keep ragged rows',
                     error_from { "a,b,c\n1\n".each_csv_record.to_a }.message
      end

      def test_short_row_under_given_headers_raises
        assert_raises(Error) { "1\n".each_csv_record(headers: [:a, :b]).to_a }
      end

      def test_skips_blank_lines
        assert_equal [{ a: "1", b: "2" }], "a,b\n\n1,2\n".each_csv_record.to_a
      end

      def test_blank_line_raises_without_skip_blanks
        assert_raises(Error) { "a,b\n\n1,2\n".each_csv_record(skip_blanks: false).to_a }
      end

      def test_blank_line_is_an_empty_field_of_one_column_without_skip_blanks
        records = "a\n\n1\n".each_csv_record(skip_blanks: false)

        assert_equal [{ a: nil }, { a: "1" }], records.to_a
      end

      def test_trailing_empty_field_is_not_short
        assert_equal [{ a: "1", b: nil }], "a,b\n1,\n".each_csv_record.to_a
      end

      def test_trailing_empty_field_after_a_blank_line_is_not_short
        assert_equal [{ a: "1", b: nil }], "a,b\n\n1,\n".each_csv_record.to_a
      end

      def test_trailing_empty_field_after_a_skipped_line_is_not_short
        records = "a,b\n#,\n1,\n".each_csv_record(skip_lines: /\A#/)

        assert_equal [{ a: "1", b: nil }], records.to_a
      end

      def test_short_row_after_a_skipped_line_raises
        assert_raises(Error) { "a,b\n#,\n1\n".each_csv_record(skip_lines: /\A#/).to_a }
      end

      def test_quoted_multiline_field_with_trailing_empty_field_is_not_short
        assert_equal [{ a: "x\ny", b: nil }], "a,b\n\"x\ny\",\n".each_csv_record.to_a
      end

      def test_converted_trailing_nil_is_not_short
        converter = -> { it == "-" ? nil : it }
        records = "a,b\n1,-\n".each_csv_record(converters: converter)

        assert_equal [{ a: "1", b: nil }], records.to_a
      end

      def test_short_tsv_row_raises
        assert_raises(Error) { "a\tb\n1\n".each_tsv_record.to_a }
      end

      def test_trailing_empty_field_of_crlf_lines_is_not_short
        assert_equal [{ a: "1", b: nil }], "a,b\r\n1,\r\n".each_csv_record.to_a
      end

      def test_quoted_newline_in_a_crlf_file_with_trailing_empty_field_is_not_short
        assert_equal [{ a: "x\ny", b: nil }], "a,b\r\n\"x\ny\",\r\n".each_csv_record.to_a
      end

      def test_trailing_empty_field_from_an_io_is_not_short
        io = StringIO.new("a,b\n1,\n")

        assert_equal [{ a: "1", b: nil }], io.each_csv_record.to_a
      end

      def test_short_rows_are_kept_without_headers
        records = "a,b\n1\n".each_csv_record(headers: false)

        assert_equal [["a", "b"], ["1"]], records.to_a
      end

      def test_blank_lines_are_kept_without_headers
        records = "a\n\n1\n".each_csv_record(headers: false)

        assert_equal [["a"], [], ["1"]], records.to_a
      end

      def test_trailing_empty_field_under_liberal_parsing_is_not_short
        records = %(a,b\n1 "x",\n).each_csv_record(liberal_parsing: true)

        assert_equal [{ a: '1 "x"', b: nil }], records.to_a
      end

      def test_trailing_empty_field_under_strip_is_not_short
        records = %(a,b\n "1" ,\n).each_csv_record(strip: true)

        assert_equal [{ a: "1", b: nil }], records.to_a
      end

      def test_short_row_with_a_given_row_sep_raises
        assert_includes error_from { %("h","i"|"x"|).each_csv_record(row_sep: "|").to_a }.message,
                        'row ["x"] has fewer fields'
      end
    end
  end
end
