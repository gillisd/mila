require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentTableTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def records
        [{ name: "a", size: 1 }, { name: "b", size: 2 }]
      end

      def test_to_table_reads_hash_values_under_their_own_header
        assert_equal [2, 3], Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }]).to_table[:b]
      end

      def test_to_table_without_headers_takes_headers_from_the_first_item
        document = Document.for([{ a: 1 }, { a: 2 }], headers: false)

        assert_equal [:a], document.to_table.headers
      end

      def test_to_table_without_headers_names_positional_items
        assert_equal 'first item ["a", "b"] has no names to use as table headers; pass headers: true or an Array',
                     error_from { Document.for([%w[a b], %w[c d]], headers: false).to_table }.message
      end

      def test_to_table_without_headers_keeps_every_item
        rows = Document.for([{ a: 1 }, { a: 2 }], headers: false).to_table.map(&:to_h)

        assert_equal [{ a: 1 }, { a: 2 }], rows
      end

      def test_to_table_with_given_headers_keeps_every_item
        rows = Document.for([[1, 2], [3, 4]], headers: [:x, :y]).to_table.map(&:fields)

        assert_equal [[1, 2], [3, 4]], rows
      end

      def test_to_table_without_headers_of_a_single_pass_source
        source = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }
        rows = Document.for(source, headers: false).to_table.map(&:fields)

        assert_equal [["x"], ["y"]], rows
      end

      def test_to_table_headers
        document = Document.for(records)

        assert_equal [:name, :size], document.to_table.headers
      end

      def test_to_table_rows
        rows = Document.for(records).to_table.map(&:to_h)

        assert_equal records, rows
      end

      def test_to_table_names_given_headers_that_do_not_fit
        assert_equal "headers [:a] do not fit the fields of the first item, {a: 1, b: 2}",
                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:a]).to_table }.message
      end

      def test_to_table_names_a_first_row_taken_as_headers_that_is_not_text
        assert_equal "first item [1, 2] was taken as headers; pass headers: false to write it as data",
                     error_from { Document.for([[1, 2], [3, 4]]).to_table }.message
      end

      def test_to_table_of_an_empty_source_with_given_headers
        document = Document.for([], headers: [:a, :b])

        assert_equal [:a, :b], document.to_table.headers
      end
    end
  end
end
