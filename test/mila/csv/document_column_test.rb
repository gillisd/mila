require_relative "../../test_helper"
require "csv"

module Mila
  module CSV
    class DocumentColumnTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def test_to_s_names_a_csv_row_with_a_repeated_header
        row = ::CSV::Row.new(%w[a a], [1, 2])

        assert_equal "item #{row.inspect} has the field name :a more than once",
                     error_from { Document.for([row]).to_s }.message
      end

      def test_to_s_names_an_item_with_a_field_the_first_item_lacks
        assert_equal "item {b: 3, c: 4} has fields [:c] that the first item has no column for",
                     error_from { Document.for([{ a: 1, b: 2 }, { b: 3, c: 4 }]).to_s }.message
      end

      def test_row_after_a_record_raises
        assert_equal "item [3] is a row, but the first item, {a: 1, b: 2}, is a record",
                     error_from { Document.for([{ a: 1, b: 2 }, [3]]).to_s }.message
      end

      def test_record_after_a_row_raises
        assert_equal 'item {total: 2, id: 1} is a record, but the first item, ["id", "total"], is a row',
                     error_from { Document.for([%w[id total], { total: 2, id: 1 }]).to_s }.message
      end

      def test_given_headers_are_written_above_rows
        document = Document.for([[1, 2], [3, 4]], headers: [:a, :b])

        assert_equal "a,b\n1,2\n3,4\n", document.to_s
      end
    end
  end
end
