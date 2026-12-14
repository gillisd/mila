require_relative "../../test_helper"

module Mila
  module CSV
    class EnumerableMethodsTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      class Shelf
        include ::Enumerable
        include EnumerableMethods

        def each(&)
          [{ name: "a", size: 1 }].each(&)
        end
      end

      def subject
        @subject ||= Shelf.new
      end

      def test_to_csv
        assert_equal "name,size\na,1\n", subject.to_csv
      end

      def test_to_csv_without_headers
        assert_equal "a,1\n", subject.to_csv(headers: false)
      end

      def test_to_csv_with_options
        assert_equal "name;size\na;1\n", subject.to_csv(col_sep: ";")
      end

      def test_to_csv_passes_csv_options_through
        assert_equal "name,size\r\na,1\r\n", subject.to_csv(row_sep: "\r\n")
      end

      def test_to_tsv
        assert_equal "name\tsize\na\t1\n", subject.to_tsv
      end

      def test_to_tsv_without_headers
        assert_equal "a\t1\n", subject.to_tsv(headers: false)
      end

      def test_to_csv_table
        assert_equal [{ name: "a", size: 1 }], subject.to_csv_table.map(&:to_h)
      end

      def test_to_csv_table_without_headers
        assert_equal [{ name: "a", size: 1 }], subject.to_csv_table(headers: false).map(&:to_h)
      end

      def test_to_csv_table_with_given_headers
        assert_equal [:label, :count], subject.to_csv_table(headers: [:label, :count]).headers
      end

      def test_to_csv_document
        assert_instance_of Document, subject.to_csv_document
      end

      def test_to_csv_document_without_headers
        refute subject.to_csv_document(headers: false).headers
      end

      def test_write_csv
        io = StringIO.new
        subject.write_csv(io)

        assert_equal "name,size\na,1\n", io.string
      end

      def test_write_csv_without_headers
        io = StringIO.new
        subject.write_csv(io, headers: false)

        assert_equal "a,1\n", io.string
      end

      def test_to_tsv_takes_options
        assert_equal "'name'\t'size'\n'a'\t'1'\n", Shelf.new.to_tsv(quote_char: "'", force_quotes: true)
      end

      def test_to_tsv_takes_a_given_col_sep
        assert_equal "name;size\na;1\n", Shelf.new.to_tsv(col_sep: ";")
      end

      def test_write_csv_rejects_a_path
        assert_raises(ArgumentError) { Shelf.new.write_csv("out.csv") }
      end

      def test_write_csv_rejects_a_pathname
        assert_raises(ArgumentError) { Shelf.new.write_csv(Pathname("out.csv")) }
      end
    end
  end
end
