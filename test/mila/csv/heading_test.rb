require_relative "../../test_helper"

module Mila
  module CSV
    class HeadingTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def test_given_names_are_symbols
        assert_equal [:a, :b], Heading.for(["a", :b]).given_names
      end

      def test_no_given_names_without_an_array
        assert_nil Heading.for(true).given_names
      end

      def test_rejects_nil
        assert_raises(ArgumentError) { Heading.for(nil) }
      end

      def test_rejects_repeated_given_names
        assert_equal "headers must name each column once, not [:a, \"a\"]",
                     error_from { Heading.for([:a, "a"]) }.message
      end

      def test_true_takes_the_names_of_the_first_item
        assert_predicate Heading.for(true), :first_item_names?
      end

      def test_false_takes_the_first_item_as_data
        assert_predicate Heading.for(false), :first_item_data?
      end

      def test_written_by_default
        assert_predicate Heading.for(true), :written?
      end

      def test_not_written_without_write_headers
        refute_predicate Heading.for(true, write_headers: false), :written?
      end

      def test_not_written_without_headers
        refute_predicate Heading.for(false), :written?
      end

      def test_for_table_is_written
        assert_predicate Heading.for(false).for_table, :written?
      end

      def test_for_table_is_for_a_table
        assert_predicate Heading.for(true).for_table, :table?
      end
    end
  end
end
