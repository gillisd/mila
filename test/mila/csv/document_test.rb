require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentTest < ::Minitest::Test
      include Support::Rescue

      def records
        [{ name: "a", size: 1 }, { name: "b", size: 2 }]
      end

      def subject
        @subject ||= Document.for(records)
      end

      def test_to_s_writes_hash_values_under_their_own_header
        assert_equal "a,b\n1,2\n4,3\n", Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }]).to_s
      end

      def test_to_s_keeps_every_value_under_repeated_headers
        rows = ::CSV.parse("a,a\n1,2\n", headers: true).each.to_a

        assert_equal "a,a\n1,2\n", Document.for(rows).to_s
      end

      def test_to_s_names_an_item_with_a_field_the_first_item_lacks
        assert_equal "item {b: 3, c: 4} has fields [:c] that the first item has no column for",
                     error_from { Document.for([{ a: 1, b: 2 }, { b: 3, c: 4 }]).to_s }.message
      end

      def test_to_s_names_an_item_with_more_repeats_of_a_header
        rows = [::CSV::Row.new(%w[a a], [1, 2]), ::CSV::Row.new(%w[a a a], [3, 4, 5])]

        assert_kind_of(Mila::CSV::Error, error_from { Document.for(rows).to_s })
      end

      def test_to_s_names_a_positional_item_longer_than_the_columns
        assert_equal "item [1, 2, 3] has 3 values but the first item has 1 column",
                     error_from { Document.for([{ a: 1 }, [1, 2, 3]]).to_s }.message
      end

      def test_to_s_leaves_a_missing_key_empty
        assert_equal "a,b\n1,2\n,3\n", Document.for([{ a: 1, b: 2 }, { b: 3 }]).to_s
      end

      def test_to_s_keeps_given_headers_positional
        assert_equal "x,y\n1,2\n", Document.for([{ a: 1, b: 2 }], headers: [:x, :y]).to_s
      end

      def test_to_s_of_a_lazy_enumerator
        assert_equal "a\n1\n", Document.for([{ a: 1 }].lazy).to_s
      end

      def test_to_s_keeps_stop_iteration_from_the_source
        source = Enumerator.new { raise StopIteration, "source ran out" }

        assert_raises(StopIteration) { Document.for(source).to_s }
      end

      def test_to_s_orders_values_by_the_first_item_under_given_headers
        assert_equal "x,y\n1,2\n4,3\n", Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: [:x, :y]).to_s
      end

      def test_to_s_orders_values_by_the_first_item_without_headers
        assert_equal "1,2\n4,3\n", Document.for([{ a: 1, b: 2 }, { b: 3, a: 4 }], headers: false).to_s
      end

      def test_to_s_writes_the_first_item_of_a_single_pass_source
        source = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }

        assert_equal "v\nx\ny\n", Document.for(source).to_s
      end

      def test_with_headers_twice_writes_the_same_csv
        assert_equal "a\nx\ny\n", Document.for([{ "a" => "x" }, { "a" => "y" }]).with_headers.to_s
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

      def test_header_values_without_headers_names_a_first_row_that_is_not_text
        assert_equal "first item [1, 2] has values that are not text, so it has no header values",
                     error_from { Document.for([[1, 2]], headers: false).header_values }.message
      end

      def test_header_values_returns_given_headers
        assert_equal [:x, :y], Document.for([{ a: 1, b: 2 }], headers: [:x, :y]).header_values
      end

      def test_header_values_returns_given_headers_over_a_first_row_that_is_not_text
        assert_equal [:a, :b], Document.for([[1, 2]], headers: [:a, :b]).header_values
      end

      def test_to_s_names_given_headers_of_the_wrong_length
        assert_equal "headers [:x] name 1 column but the first item has 2",
                     error_from { Document.for([{ a: 1, b: 2 }], headers: [:x]).to_s }.message
      end

      def test_write_names_given_headers_of_the_wrong_length
        assert_equal "headers [:x, :y, :z] name 3 columns but the first item has 2",
                     error_from { Document.for([[1, 2]], headers: [:x, :y, :z]).write(StringIO.new) }.message
      end

      def test_header_values_names_a_first_item_without_fields
        assert_equal "first item {} has no fields to use as columns",
                     error_from { Document.for([{}]).header_values }.message
      end

      def test_to_s_rejects_unsupported_items
        assert_raises(Error) { Document.for([1, 2]).to_s }
      end

      def test_self_for_extracts_header_values
        assert_equal [:name, :size], subject.header_values
      end

      def test_self_for_turns_headers_on
        assert subject.headers
      end

      def test_self_for_defaults_col_sep
        assert_equal ",", subject.col_sep
      end

      def test_self_for_takes_col_sep
        assert_equal ";", Document.for(records, col_sep: ";").col_sep
      end

      def test_self_for_takes_an_enumerator
        assert_equal [:name, :size], Document.for(records.each).header_values
      end

      def test_self_for_keeps_given_headers
        assert_equal ["label", "count"], Document.for(records, headers: ["label", "count"]).headers
      end

      def test_self_for_without_headers
        refute Document.for(records, headers: false).headers
      end

      def test_self_for_rejects_other_headers
        assert_equal "headers must be true, false or an Array, not nil",
                     error_from { Document.for([], headers: nil) }.message
      end

      def test_to_s
        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_to_s_with_given_headers
        assert_equal "label,count\na,1\nb,2\n", Document.for(records, headers: [:label, :count]).to_s
      end

      def test_to_s_without_headers
        assert_equal "a,1\nb,2\n", Document.for(records, headers: false).to_s
      end

      def test_to_s_with_col_sep
        assert_equal "name;size\na;1\nb;2\n", Document.for(records, col_sep: ";").to_s
      end

      def test_to_s_of_arrays_writes_the_header_row_once
        assert_equal "name,size\na,1\n", Document.for([["name", "size"], ["a", 1]]).to_s
      end

      def test_to_s_of_arrays_without_headers
        assert_equal "name,size\na,1\n", Document.for([["name", "size"], ["a", 1]], headers: false).to_s
      end

      def test_to_s_of_nothing
        assert_empty Document.for([]).to_s
      end

      def test_to_s_twice
        subject.to_s

        assert_equal "name,size\na,1\nb,2\n", subject.to_s
      end

      def test_with_col_sep
        assert_equal "name\tsize\na\t1\nb\t2\n", subject.with_col_sep("\t").to_s
      end

      def test_with_col_sep_keeps_the_original
        subject.with_col_sep("\t")

        assert_equal ",", subject.col_sep
      end

      def test_with_headers
        assert_equal "name,size\na,1\nb,2\n", Document.for(records, headers: false).with_headers.to_s
      end

      def test_with_headers_of_nothing
        assert_empty Document.for([], headers: false).with_headers.to_s
      end

      def test_write
        io = StringIO.new
        subject.write(io)

        assert_equal "name,size\na,1\nb,2\n", io.string
      end
    end
  end
end
