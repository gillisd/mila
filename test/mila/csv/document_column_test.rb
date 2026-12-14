require_relative "../../test_helper"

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

        assert_kind_of(Mila::CSV::Error, error_from { Document.for(rows).to_s })
      end

      def test_to_s_names_a_positional_item_longer_than_the_columns
        assert_equal "item [1, 2, 3] has more values than the first item has columns",
                     error_from { Document.for([{ a: 1 }, [1, 2, 3]]).to_s }.message
      end

      def test_to_s_leaves_the_missing_values_of_a_short_positional_item_empty
        assert_equal "a,b\n1,2\n3,\n", Document.for([{ a: 1, b: 2 }, [3]]).to_s
      end
    end
  end
end
