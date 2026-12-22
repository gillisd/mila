require_relative "../../test_helper"

module Mila
  module CSV
    class HeadingTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def test_given_names_are_symbols
        heading = Heading.for(["a", :b])

        assert_equal [:a, :b], heading.given_names
      end

      def test_no_given_names_without_an_array
        heading = Heading.for(true)

        assert_nil heading.given_names
      end

      def test_rejects_nil
        assert_raises(ArgumentError) { Heading.for(nil) }
      end

      def test_rejects_repeated_given_names
        assert_equal "headers must name each column once, not [:a, \"a\"]",
                     error_from { Heading.for([:a, "a"]) }.message
      end

      def test_true_takes_the_names_of_the_first_item
        heading = Heading.for(true)

        assert_predicate heading, :first_item_names?
      end

      def test_false_takes_the_first_item_as_data
        heading = Heading.for(false)

        assert_predicate heading, :first_item_data?
      end

      def test_written_by_default
        heading = Heading.for(true)

        assert_predicate heading, :written?
      end

      def test_not_written_without_write_headers
        heading = Heading.for(true, write_headers: false)

        refute_predicate heading, :written?
      end

      def test_not_written_without_headers
        heading = Heading.for(false)

        refute_predicate heading, :written?
      end

      def test_for_table_is_written
        heading = Heading.for(false)

        assert_predicate heading.for_table, :written?
      end

      def test_for_table_is_for_a_table
        heading = Heading.for(true)

        assert_predicate heading.for_table, :table?
      end
    end
  end
end
