require_relative "../../test_helper"

module Mila
  module Refinements
    class StringTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Refinements::String

      def test_camelize
        assert_equal "CamelCaseString", "camel_case_string".camelize
      end

      def test_camelize_single_word
        assert_equal "Person", "person".camelize
      end

      def test_camelize_keeps_existing_camel_case
        assert_equal "PriceHistory", "PriceHistory".camelize
      end

      def test_camelize_empty
        assert_empty "".camelize
      end

      def test_underscore
        assert_equal "camel_case_string", "CamelCaseString".underscore
      end

      def test_underscore_lower_camel
        assert_equal "tokens_left", "tokensLeft".underscore
      end

      def test_underscore_acronym
        assert_equal "html_parser", "HTMLParser".underscore
      end

      def test_underscore_digits
        assert_equal "token2_count", "Token2Count".underscore
      end

      def test_underscore_underscored
        assert_equal "already_underscored", "already_underscored".underscore
      end

      def test_underscore_empty
        assert_empty "".underscore
      end

      def test_camelize_lower
        camelized = "camel_case_string".camelize(first_letter: :lower)

        assert_equal "camelCaseString", camelized
      end

      def test_camelize_slash_to_module_separator
        assert_equal "Mila::Shell", "mila/shell".camelize
      end

      def test_underscore_module_separator
        assert_equal "mila/shell", "Mila::Shell".underscore
      end

      def test_underscore_dash
        assert_equal "price_list", "price-list".underscore
      end

      def test_dasherize
        assert_equal "multiple-underscores-replaced", "multiple_underscores_replaced".dasherize
      end

      def test_dasherize_dasherized
        assert_equal "no-change", "no-change".dasherize
      end

      def test_dasherize_empty
        assert_empty "".dasherize
      end

      def test_titleize
        assert_equal "Camel Case String", "camel_case_string".titleize
      end

      def test_titleize_single_word
        assert_equal "Person", "person".titleize
      end

      def test_titleize_empty
        assert_empty "".titleize
      end

      def test_to_pathname
        expected_path = ::Pathname.new("/tmp/file.txt")

        assert_equal expected_path, "/tmp/file.txt".to_pathname
      end

      def test_parse_json
        assert_equal({ key: "value" }, '{"key": "value"}'.parse_json)
      end

      def test_parse_json_rejects_invalid_json
        assert_raises(::JSON::ParserError) { "nope".parse_json }
      end

      def test_increment_version
        assert_equal "2.4.6", "2.4.5".increment_version
      end

      def test_increment_version_carries_no_overflow
        assert_equal "1.0.10", "1.0.9".increment_version
      end

      def test_increment_version_two_components
        assert_equal "1.3", "1.2".increment_version
      end

      def test_increment_version_single_component
        assert_equal "1", "0".increment_version
      end

      def test_increment_version_rejects_a_non_numeric_last_component
        assert_kind_of(ArgumentError, error_from { "1.2.beta".increment_version })
      end

      def test_increment_version_reads_zero_padded_components_as_decimal
        assert_equal "1.2.11", "1.2.010".increment_version
      end

      def test_increment_version_many_components
        assert_equal "1.2.3.4.5.6", "1.2.3.4.5.5".increment_version
      end
    end
  end
end
