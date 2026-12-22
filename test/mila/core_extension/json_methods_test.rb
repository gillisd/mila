require_relative "../../test_helper"

module Mila
  module CoreExtension
    class JSONMethodsTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Refinements::JSON

      def subject
        @subject ||= load_fixture "json_1.json", format: :string
      end

      def test_self_parse_symbolized
        control = JSON.parse(subject, symbolize_names: true)
        parsed = JSON.parse_symbolized(subject)

        assert_equal control, parsed
      end

      def test_self_parse_symbolized_symbolizes_names
        parsed = JSON.parse_symbolized('{"id": 1}')

        assert_equal({ id: 1 }, parsed)
      end

      def test_self_parse_symbolized_passes_options_to_json
        assert_kind_of(JSON::NestingError, error_from { JSON.parse_symbolized("[[1]]", max_nesting: 1) })
      end
    end
  end
end
