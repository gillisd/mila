require_relative "../../test_helper"

module Mila
  module CSV
    class DocumentOptionTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def subject
        @subject ||= Document.for([{ a: 1 }])
      end

      def test_with_checks_the_headers
        assert_kind_of(ArgumentError, error_from { subject.with(headers: nil) })
      end

      def test_self_for_rejects_headers_that_are_not_names
        assert_equal "headers must be true, false or an Array of Strings or Symbols, not [1]",
                     error_from { Document.for([{ a: 1 }], headers: [1]) }.message
      end

      def test_to_s_passes_csv_options_through
        assert_equal "\"a\"\n\"1\"\n", Document.for([{ a: 1 }], force_quotes: true).to_s
      end

      def test_to_s_of_a_csv_row_with_a_blank_header_raises_a_csv_error
        rows = ::CSV.parse("a,\n1,2\n", headers: true).each.to_a

        assert_equal %(item #{rows.first.inspect} has field names that are not text: [nil]),
                     error_from { Document.for(rows).to_s }.message
      end

      def test_to_s_of_an_empty_source_writes_the_given_headers
        assert_equal "a,b\n", Document.for([], headers: [:a, :b]).to_s
      end

      def test_self_for_rejects_empty_headers
        assert_raises(ArgumentError) { Document.for([{ a: 1 }], headers: []) }
      end

      def test_write_headers_false_leaves_out_the_header_row
        assert_equal "1\n", Document.for([{ a: 1 }], write_headers: false).to_s
      end
    end
  end
end
