require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class DocumentColumnTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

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

        assert_equal "item #{rows.last.inspect} has fields [:a] that the first item has no column for",
                     error_from { Document.for(rows).to_s }.message
      end

      def test_to_s_names_a_positional_item_longer_than_the_columns
        assert_equal "item [1, 2, 3] has more values than the first item has columns",
                     error_from { Document.for([{ a: 1 }, [1, 2, 3]]).to_s }.message
      end

      def test_to_s_leaves_the_missing_values_of_a_short_positional_item_empty
        assert_equal "a,b\n1,2\n3,\n", Document.for([{ a: 1, b: 2 }, [3]]).to_s
      end

      def test_given_headers_bound_the_width_of_positional_rows
        assert_equal "item [3, 4, 5] has more values than the first item has columns",
                     error_from { Document.for([[1, 2], [3, 4, 5]], headers: [:a, :b]).to_s }.message
      end

      def test_hashes_after_a_header_row_are_written_by_name
        assert_equal "id,total\n1,2\n", Document.for([%w[id total], { total: 2, id: 1 }]).to_s
      end

      def test_item_with_names_but_no_values_raises_a_csv_error
        names_only = Object.new.tap { it.define_singleton_method(:keys) { [:a] } }

        assert_kind_of(Error, error_from { Document.for([{ a: 1 }, names_only]).to_s })
      end

      def test_given_headers_naming_the_fields_in_another_order_pick_them_by_name
        assert_equal "a,b\n1,2\n", Document.for([{ b: 2, a: 1 }], headers: [:a, :b]).to_s
      end

      def test_given_headers_with_new_names_rename_by_position
        assert_equal "x,y\n2,1\n", Document.for([{ b: 2, a: 1 }], headers: [:x, :y]).to_s
      end

      def test_given_headers_matching_a_header_row_write_it_once
        assert_equal "a,b\n1,2\n", Document.for([[:a, :b], [1, 2]], headers: [:a, :b]).to_s
      end

      def test_given_headers_name_the_columns_of_positional_rows
        assert_equal "a,b\n1,2\n3,4\n", Document.for([[1, 2], { b: 4, a: 3 }], headers: [:a, :b]).to_s
      end

      def test_a_first_row_of_numbers_is_data_under_given_headers
        assert_equal "1,2\n1,2\n3,4\n", Document.for([[1, 2], [3, 4]], headers: ["1", "2"]).to_s
      end

      def test_given_headers_reordering_a_header_row_reorder_its_columns
        assert_equal "b,a\n2,1\n", Document.for([[:a, :b], [1, 2]], headers: [:b, :a]).to_s
      end

      def test_given_headers_repeating_a_header_row_name_keep_every_column
        assert_equal "a,a\n1,2\n", Document.for([[:a, :a], [1, 2]], headers: [:a, :a]).to_s
      end
    end
  end
end
