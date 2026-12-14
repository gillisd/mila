require_relative "../../test_helper"

module Mila
  module CSV
    class LayoutTest < ::Minitest::Test
      parallelize_me!

      def test_hash_columns
        assert_equal [:id, :total], Layout.for(Record.new({ id: 1, total: 2 }), headers: true).column_names
      end

      def test_array_first_item_is_the_header
        assert_predicate Layout.for(Record.new([:id]), headers: true), :header_item?
      end

      def test_array_without_headers_is_data
        refute_predicate Layout.for(Record.new([:id]), headers: false), :header_item?
      end

      def test_value_layout
        assert_predicate Layout.for(Record.new(1), headers: true), :values?
      end
    end
  end
end
