require_relative "../../test_helper"

module Mila
  module CSV
    class InputHeaderTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_splits_string_headers_with_quote_char
        records = "1,2\n".each_csv_record(headers: "'x,y',z", quote_char: "'")

        assert_equal [{ "x,y" => "1", "z" => "2" }], records.to_a
      end

      def test_keeps_dots_in_header_names
        assert_equal [{ "a.b": "1" }], "a.b\n1\n".each_csv_record.to_a
      end

      def test_round_trips_nested_hashes
        assert_equal [{ "a.b": "1" }], [{ a: { b: 1 } }].to_csv.each_csv_record.to_a
      end

      def test_drops_the_dot_that_ends_an_abbreviation
        assert_equal [{ order_no: "1" }], "Order No.\n1\n".each_csv_record.to_a
      end
    end
  end
end
