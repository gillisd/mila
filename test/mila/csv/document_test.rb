require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def records
        [{ name: "a", size: 1 }, { name: "b", size: 2 }]
      end

      def subject
        @subject ||= Document.for(records)
      end

      def test_to_s_writes_hash_values_under_their_own_header
        document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }])

        assert_equal "a,b\n1,2\n4,3\n", document.to_s
      end

      def test_column_names_names_an_empty_positional_first_item
        assert_equal "first item [] has no fields to use as columns",
                     error_from { Document.for([[]]).column_names }.message
      end

      def test_to_s_leaves_a_missing_key_empty
        document = Document.for([{ a: 1, b: 2 }, { b: 3 }])

        assert_equal "a,b\n1,2\n,3\n", document.to_s
      end

      def test_to_s_keeps_given_headers_positional
        document = Document.for([{ a: 1, b: 2 }], headers: [:x, :y])

        assert_equal "x,y\n1,2\n", document.to_s
      end

      def test_to_s_of_a_lazy_enumerator
        document = Document.for([{ a: 1 }].lazy)

        assert_equal "a\n1\n", document.to_s
      end

      def test_to_s_keeps_stop_iteration_from_the_source
        source = Enumerator.new { raise StopIteration, "source ran out" }

        assert_raises(StopIteration) { Document.for(source).to_s }
      end

      def test_to_s_orders_values_by_the_first_item_under_given_headers
        document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: [:x, :y])

        assert_equal "x,y\n1,2\n4,3\n", document.to_s
      end

      def test_to_s_orders_values_by_the_first_item_without_headers
        document = Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: false)

        assert_equal "1,2\n4,3\n", document.to_s
      end

      def test_to_s_writes_the_first_item_of_a_single_pass_source
        source = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }
        document = Document.for(source)

        assert_equal "v\nx\ny\n", document.to_s
      end

      def test_to_s_names_a_first_row_that_cannot_be_headers
        assert_equal "first item [1, 2] was taken as headers; pass headers: false to write it as data",
                     error_from { Document.for([[1, 2], [3, 4]]).to_s }.message
      end

      def test_to_s_names_a_first_item_without_fields
        assert_equal "first item {} has no fields to use as columns", error_from { Document.for([{}]).to_s }.message
      end

      def test_to_s_names_an_empty_first_row
        assert_equal "first item [] has no fields to use as columns",
                     error_from { Document.for([[], { a: 1 }]).to_s }.message
      end

      def test_to_s_without_headers_names_an_empty_first_row
        assert_equal "first item [] has no fields to use as columns",
                     error_from { Document.for([[]], headers: false).to_s }.message
      end

      def test_column_names_without_headers_of_positional_rows
        document = Document.for([[1, 2]], headers: false)

        assert_equal [], document.column_names
      end

      def test_column_names_returns_given_headers
        document = Document.for([{ a: 1, b: 2 }], headers: [:x, :y])

        assert_equal [:x, :y], document.column_names
      end

      def test_column_names_returns_given_headers_over_a_first_row_that_is_not_text
        document = Document.for([[1, 2]], headers: [:a, :b])

        assert_equal [:a, :b], document.column_names
      end

      def test_to_s_names_given_headers_of_the_wrong_length
        assert_equal "headers [:x] do not fit the fields of the first item, {a: 1, b: 2}",
                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x]).to_s }.message
      end

      def test_write_names_given_headers_of_the_wrong_length
        assert_equal "headers [:x, :y, :z] do not fit the fields of the first item, [1, 2]",
                     error_from { Document.for([[1, 2]], headers: [:x, :y, :z]).write(StringIO.new) }.message
      end

      def test_column_names_names_a_first_item_without_fields
        assert_equal "first item {} has no fields to use as columns",
                     error_from { Document.for([{}]).column_names }.message
      end

      def test_to_s_writes_values_as_one_line
        document = Document.for([1, 2])

        assert_equal "1,2\n", document.to_s
      end

      def test_self_for_extracts_column_names
        assert_equal [:name, :size], subject.column_names
      end

      def test_self_for_takes_an_enumerator
        document = Document.for(records.each)

        assert_equal [:name, :size], document.column_names
      end

      def test_self_for_rejects_other_headers
        assert_equal "headers must be true, false or an Array of Strings or Symbols, not nil",
                     error_from { Document.for([], headers: nil) }.message
      end

      def test_to_s
        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_to_s_with_given_headers
        document = Document.for(records, headers: [:label, :count])

        assert_equal "label,count\na,1\nb,2\n", document.to_s
      end

      def test_to_s_without_headers
        document = Document.for(records, headers: false)

        assert_equal "a,1\nb,2\n", document.to_s
      end

      def test_to_s_with_col_sep
        document = Document.for(records, col_sep: ";")

        assert_equal "name;size\na;1\nb;2\n", document.to_s
      end

      def test_to_s_of_arrays_writes_the_header_row_once
        document = Document.for([["name", "size"], ["a", 1]])

        assert_equal "name,size\na,1\n", document.to_s
      end

      def test_to_s_of_arrays_without_headers
        document = Document.for([["name", "size"], ["a", 1]], headers: false)

        assert_equal "name,size\na,1\n", document.to_s
      end

      def test_to_s_of_nothing
        document = Document.for([])

        assert_empty document.to_s
      end

      def test_to_s_twice
        subject.to_s

        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_write
        io = StringIO.new
        subject.write(io)

        assert_equal "name,size\na,1\nb,2\n", io.string
      end

      def test_column_names_rejects_given_headers_that_do_not_fit
        assert_equal "headers [:x, :y, :z] do not fit the fields of the first item, {a: 1, b: 2}",
                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x, :y, :z]).column_names }.message
      end

      def test_column_names_of_empty_source_with_given_headers
        document = Document.for([], headers: ["a"])

        assert_equal [:a], document.column_names
      end
    end
  end
end
