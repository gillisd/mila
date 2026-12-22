require_relative "../../test_helper"

module Mila
  module CSV
    class OutputMethodsTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      class Shelf
        include ::Enumerable
        include OutputMethods
        include CollectionMethods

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
        csv = subject.to_csv(headers: false)

        assert_equal "a,1\n", csv
      end

      def test_to_csv_with_options
        csv = subject.to_csv(col_sep: ";")

        assert_equal "name;size\na;1\n", csv
      end

      def test_to_csv_passes_csv_options_through
        csv = subject.to_csv(row_sep: "\r\n")

        assert_equal "name,size\r\na,1\r\n", csv
      end

      def test_to_tsv
        assert_equal "name\tsize\na\t1\n", subject.to_tsv
      end

      def test_to_tsv_without_headers
        tsv = subject.to_tsv(headers: false)

        assert_equal "a\t1\n", tsv
      end

      def test_to_csv_table
        rows = subject.to_csv_table.map(&:to_h)

        assert_equal [{ name: "a", size: 1 }], rows
      end

      def test_to_csv_table_without_headers
        rows = subject.to_csv_table(headers: false).map(&:to_h)

        assert_equal [{ name: "a", size: 1 }], rows
      end

      def test_to_csv_table_with_given_headers
        table = subject.to_csv_table(headers: [:label, :count])

        assert_equal [:label, :count], table.headers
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
        tsv = Shelf.new.to_tsv(quote_char: "'", force_quotes: true)

        assert_equal "'name'\t'size'\n'a'\t'1'\n", tsv
      end

      def test_to_tsv_takes_a_given_col_sep
        tsv = Shelf.new.to_tsv(col_sep: ";")

        assert_equal "name;size\na;1\n", tsv
      end

      def test_write_csv_rejects_a_path
        assert_raises(ArgumentError) { Shelf.new.write_csv("out.csv") }
      end

      def test_write_csv_rejects_a_pathname
        path = Pathname("out.csv")

        assert_raises(ArgumentError) { Shelf.new.write_csv(path) }
      end
    end
  end
end
