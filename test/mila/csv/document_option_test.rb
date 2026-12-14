require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentOptionTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def subject
        @subject ||= Document.for([{ a: 1 }])
      end

      def test_with_checks_the_headers
        assert_kind_of(ArgumentError, error_from { subject.with(headers: nil) })
      end

      def test_self_for_rejects_headers_that_are_not_names
        assert_equal "headers must be true, false or an Array of Strings or Symbols, not [1]",
                     error_from { Document.for([{ a: 1 }], headers: [1]) }.message
      end

      def test_to_s_passes_csv_options_through
        assert_equal "\"a\"\n\"1\"\n", Document.for([{ a: 1 }], force_quotes: true).to_s
      end

      def test_to_s_of_a_csv_row_with_a_blank_header_raises_a_csv_error
        rows = ::CSV.parse("a,\n1,2\n", headers: true).each.to_a

        assert_equal %(item #{rows.first.inspect} has field names that are not text: [nil]),
                     error_from { Document.for(rows).to_s }.message
      end

      def test_to_s_of_an_empty_source_writes_the_given_headers
        assert_equal "a,b\n", Document.for([], headers: [:a, :b]).to_s
      end

      def test_self_for_rejects_empty_headers
        assert_raises(ArgumentError) { Document.for([{ a: 1 }], headers: []) }
      end

      def test_write_headers_false_leaves_out_the_header_row
        assert_equal "1\n", Document.for([{ a: 1 }], write_headers: false).to_s
      end

      def test_given_headers_that_do_not_fit_raise_without_a_header_row
        assert_equal "headers [:x] do not fit the fields of the first item, {a: 1, b: 2}",
                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x], write_headers: false).to_s }.message
      end

      def test_given_headers_that_do_not_fit_positional_rows_raise_before_writing
        io = StringIO.new
        error_from { Document.for([[1, 2, 3], [4, 5, 6]], headers: [:a, :b], write_headers: false).write(io) }

        assert_equal "", io.string
      end

      def test_rows_of_other_encodings_are_written_as_their_bytes
        assert_equal "a\n#{accented.b}\n#{latin.b}\n".b, Document.for([{ a: accented }, { a: latin }]).to_s.b
      end

      def test_cells_csv_cannot_write_raise_a_csv_error
        assert_kind_of(Error, error_from { Document.for([{ a: "a".encode(Encoding::UTF_16LE) }]).to_s })
      end

      def test_cells_of_two_encodings_in_one_row_are_written_as_their_bytes
        accented = 0xE9.chr(Encoding::UTF_8)
        latin = 0xE9.chr.force_encoding(Encoding::ISO_8859_1)

        assert_equal "a,b\n#{accented.b},#{latin.b}\n".b, Document.for([{ a: accented, b: latin }]).to_s.b
      end

      def accented
        0xE9.chr(Encoding::UTF_8)
      end

      def latin
        0xFC.chr.force_encoding(Encoding::ISO_8859_1)
      end

      def test_a_symbol_and_a_string_of_two_encodings_are_written_as_their_bytes
        assert_equal "a,b\n#{accented.b},#{latin.b}\n".b, Document.for([{ a: accented.to_sym, b: latin }]).to_s.b
      end

      def test_header_names_of_two_encodings_are_written_as_their_bytes
        assert_equal "#{accented.b},#{latin.b}\n1,2\n".b, Document.for([{ accented.to_sym => 1, latin => 2 }]).to_s.b
      end

      def test_a_header_name_csv_cannot_write_raises_a_csv_error
        assert_kind_of(Error, error_from { Document.for([{ "a".encode(Encoding::UTF_16LE) => 1 }]).to_s })
      end

      def test_nested_keys_of_two_encodings_are_written_as_their_bytes
        assert_equal "#{accented.b}.#{latin.b}\n1\n".b, Document.for([{ accented => { latin => 1 } }]).to_s.b
      end

      def test_a_row_of_one_other_encoding_is_written_as_its_bytes
        assert_equal "a\n#{latin.b}\n".b, Document.for([{ a: latin }]).to_s.b
      end

      def test_a_nested_key_csv_cannot_write_raises_a_csv_error
        assert_kind_of(Error, error_from { Document.for([{ a: { "k".encode(Encoding::UTF_16LE) => 1 } }]).to_s })
      end

      def test_other_cells_in_a_row_written_as_bytes_are_written_as_bytes_too
        assert_equal "a,b\n#{latin.b},#{accented.b}\n".b, Document.for([{ a: latin, b: Pathname(accented) }]).to_s.b
      end
    end
  end
end
