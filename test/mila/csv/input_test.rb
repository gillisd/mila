require_relative "../../test_helper"

module Mila
  module CSV
    class InputTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_input_methods_has_no_module_functions
        assert_empty InputMethods.singleton_methods
      end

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

      def test_block_returns_the_receiver
        text = "id\n1\n"

        assert_same(text, text.each_csv_record { nil })
      end

      def test_converts_header_names_to_symbols
        assert_equal [{ order_id: "1" }], "Order ID\n1\n".each_csv_record.to_a
      end

      def test_without_headers
        records = "id\n1\n".each_csv_record(headers: false)

        assert_equal [["id"], ["1"]], records.to_a
      end

      def test_given_headers
        records = "1\n".each_csv_record(headers: [:a])

        assert_equal [{ a: "1" }], records.to_a
      end

      def test_header_converters
        records = "ID\n1\n".each_csv_record(header_converters: :downcase)

        assert_equal [{ "id" => "1" }], records.to_a
      end

      def test_converters
        records = "a\n1\n".each_csv_record(converters: :numeric)

        assert_equal [{ a: 1 }], records.to_a
      end

      def test_tsv
        assert_equal [{ a: "1", b: "2" }], "a\tb\n1\t2\n".each_tsv_record.to_a
      end

      def test_stringio
        io = StringIO.new("a\n1\n")

        assert_equal [{ a: "1" }], io.each_csv_record.to_a
      end

      def test_pipe
        begin
          reader, writer = IO.pipe
          writer.write("a\n1\n")
          writer.close

          assert_equal [{ a: "1" }], reader.each_csv_record.to_a
        ensure
          reader&.close
        end
      end

      def test_string_records_read_again
        records = "a\n1\n".each_csv_record
        records.to_a

        assert_equal [{ a: "1" }], records.to_a
      end

      def test_each_tsv_record_takes_a_given_col_sep
        records = "a;b\n1;2\n".each_tsv_record(col_sep: ";")

        assert_equal [{ a: "1", b: "2" }], records.to_a
      end

      def test_repeated_header_names_raise
        assert_equal "the header names :a more than once; read with headers: false to keep every field",
                     error_from { "a,a\n1,2\n".each_csv_record.to_a }.message
      end

      def test_rows_one_field_wider_than_the_header_line_raise
        assert_equal 'row ["1", "2"] has more fields than there are headers',
                     error_from { "a\n1,2\n".each_csv_record.to_a }.message
      end

      def test_rows_wider_than_the_header_line_raise
        assert_equal 'row ["1", "2", "3"] has more fields than there are headers',
                     error_from { "a\n1,2,3\n".each_csv_record.to_a }.message
      end

      def test_malformed_csv_raises_a_mila_error
        assert_kind_of(Error, error_from { "a\n\"1\n".each_csv_record.to_a })
      end

      def test_binary_header_that_cannot_be_converted_raises_a_mila_error
        assert_kind_of(Error, error_from { "#{0xFF.chr}a\n1\n".b.each_csv_record.to_a })
      end

      def test_errors_from_the_block_are_left_alone
        failing = -> { raise Encoding::CompatibilityError }

        assert_kind_of(Encoding::CompatibilityError, error_from { "a\n1\n".each_csv_record { failing.call } })
      end

      def test_errors_from_converters_are_left_alone
        failing = ->(_) { raise Encoding::CompatibilityError }

        assert_kind_of(Encoding::CompatibilityError, error_from { "a\n1\n".each_csv_record(converters: failing).to_a })
      end

      def test_errors_from_header_converters_are_left_alone
        failing = ->(_) { raise Encoding::CompatibilityError }

        assert_kind_of(Encoding::CompatibilityError,
                       error_from { "a\n1\n".each_csv_record(header_converters: failing).to_a })
      end

      def test_given_headers_repeating_a_name_are_misuse
        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: [:x, :x]) }
      end

      def test_empty_given_headers_are_misuse
        assert_raises(ArgumentError) { "1\n".each_csv_record(headers: []) }
      end

      def test_given_headers_are_split_with_the_column_separator
        assert_raises(ArgumentError) { "1\t2\n".each_tsv_record(headers: "x\tx") }
      end

      def test_given_headers_keep_other_separators
        records = "1\n".each_tsv_record(headers: "x,x")

        assert_equal [{ "x,x" => "1" }], records.to_a
      end

      def test_rows_wider_than_given_headers_raise
        assert_equal 'row ["1", "2", "3"] has more fields than there are headers',
                     error_from { "a,b\n1,2,3\n".each_csv_record(headers: "x,y").to_a }.message
      end

      def test_an_empty_string_of_headers_is_misuse
        assert_raises(ArgumentError) { "a\n1\n".each_csv_record(headers: "") }
      end

      def test_a_malformed_string_of_headers_is_misuse
        assert_raises(ArgumentError) { "a\n1\n".each_csv_record(headers: "x,\"y") }
      end

      def test_header_names_keep_their_letters
        first = "Pr#{0xE9.chr(Encoding::UTF_8)}nom"
        second = [0x540D, 0x524D].pack("U*")

        assert_equal [{ first.downcase.to_sym => "A", second.to_sym => "1" }],
                     "#{first},#{second}\nA,1\n".each_csv_record.to_a
      end

      def test_header_names_without_letters_are_kept_as_written
        assert_equal [{ "%": "1" }], "%\n1\n".each_csv_record.to_a
      end

      def test_given_headers_with_a_blank_name_are_misuse
        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: "x,") }
      end

      def test_more_than_one_empty_header_name_raises
        assert_equal "the header line has more than one empty name; read with headers: false to keep every field",
                     error_from { "a,,\n1,2,3\n".each_csv_record.to_a }.message
      end

      def test_header_names_lose_punctuation_around_words
        assert_equal [{ total: "1", change: "2" }], "Total ($),% Change\n1,2\n".each_csv_record.to_a
      end

      def test_given_headers_with_a_blank_string_are_misuse
        assert_raises(ArgumentError) { "1\n".each_csv_record(headers: [" "]) }
      end

      def test_blank_and_missing_header_names_are_both_empty
        assert_equal "the header line has more than one empty name; read with headers: false to keep every field",
                     error_from { " ,\n1,2\n".each_csv_record.to_a }.message
      end

      def test_given_headers_that_are_not_text_are_misuse
        assert_raises(ArgumentError) { "a,b\n1,2\n".each_csv_record(headers: [1, 2]) }
      end

      def test_return_headers_with_given_headers_ends
        assert_equal 3, Timeout.timeout(2) {
          "a,b\n1,2\n".each_csv_record(headers: %w[x y], return_headers: true).to_a
        }.size
      end
    end
  end
end
