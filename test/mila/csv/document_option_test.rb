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

      def accented
        0xE9.chr(Encoding::UTF_8)
      end

      def latin
        0xFC.chr.force_encoding(Encoding::ISO_8859_1)
      end

      def test_rows_in_other_encodings_are_written_in_the_first
        assert_equal "a\n#{accented}\n#{latin.encode(Encoding::UTF_8)}\n",
                     Document.for([{ a: accented }, { a: latin }]).to_s
      end

      def test_a_row_mixing_incompatible_encodings_raises_like_csv
        assert_raises(Encoding::CompatibilityError) { Document.for([{ a: accented, b: latin }]).to_s }
      end

      def test_write_converters_see_the_cells_of_a_non_ascii_row
        two_places = -> { it.is_a?(Float) ? format("%.2f", it) : it }

        assert_equal "n,x\n#{accented},1.50\n",
                     Document.for([{ n: accented, x: 1.5 }], write_converters: [two_places]).to_s
      end

      def test_writes_every_value_a_source_yields_per_item
        source = Enumerator.new { it.yield(:a, 1) }

        assert_equal "a,1\n", Document.for(source, headers: false).to_s
      end

      def test_empty_source_with_given_headers_and_write_headers_off_is_empty
        assert_empty Document.for([], headers: [:a], write_headers: false).to_s
      end

      def test_csv_row_is_one_record
        assert_equal "id,total\n1,2\n", Document.for(::CSV::Row.new(%w[id total], [1, 2])).to_s
      end

      def test_empty_csv_table_keeps_its_headers
        assert_equal "id,total\n", Document.for(::CSV.parse("id,total\n", headers: true)).to_s
      end

      def test_header_row_of_a_csv_table_is_written_once
        table = ::CSV.parse("id,total\n1,2\n", headers: true, return_headers: true)

        assert_equal "id,total\n1,2\n", Document.for(table).to_s
      end

      def test_csv_table_in_column_mode_writes_its_rows
        assert_equal "id,total\n1,2\n", Document.for(::CSV.parse("id,total\n1,2\n", headers: true).by_col).to_s
      end

      def test_write_rejects_a_class
        assert_raises(ArgumentError) { Document.for([1]).write(::File) }
      end
    end
  end
end
