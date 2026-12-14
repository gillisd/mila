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

        assert_equal control, JSON.parse_symbolized(subject)
      end

      def test_self_parse_symbolized_symbolizes_names
        assert_equal({ id: 1 }, JSON.parse_symbolized('{"id": 1}'))
      end

      def test_self_parse_symbolized_passes_options_to_json
        assert_kind_of(JSON::NestingError, error_from { JSON.parse_symbolized("[[1]]", max_nesting: 1) })
      end
    end
  end
end
