require_relative "../../test_helper"

module Mila
  module Ext
    class JSONMethodsTest < ::Minitest::Test
      include Support::Rescue

      using Refinements::JSON

      def subject
        @subject ||= load_fixture "json_1.json", format: :string
      end

      def test_self_hparse
        control = JSON.parse(subject, symbolize_names: true)

        assert_equal control, JSON.hparse(subject)
      end

      def test_self_hparse_symbolizes_names
        assert_equal({ id: 1 }, JSON.hparse('{"id": 1}'))
      end

      def test_self_hparse_passes_options_to_json
        assert_kind_of(JSON::NestingError, error_from { JSON.hparse("[[1]]", max_nesting: 1) })
      end
    end
  end
end
