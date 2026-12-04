# frozen_string_literal: true

require_relative  '../../test_helper'

module Mila
  module CoreExt
    class JSONMethodsTest < ::Minitest::Test
      include Support::Fixtures
      using Refinements::JSON

      def subject
        @subject ||= load_fixture "json_1.json", format: :string
      end

      def test_hparse
        control = JSON.parse(subject, symbolize_names: true)
        exp = JSON.hparse subject

        assert_equal control, exp
      end
    end
  end
end
