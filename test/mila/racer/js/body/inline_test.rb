require_relative "../../../../test_helper"

module Mila
  module Racer
    module JS
      module Body
        class InlineTest < ::Minitest::Test
          def test_load_defaults_to_nothing
            assert_empty Inline.new.load
          end

          def test_load_given_body
            assert_equal "1 + 1", Inline.new("1 + 1").load
          end

          def test_open
            subject = Inline.new
            subject.open { "2 + 2" }

            assert_equal "2 + 2", subject.load
          end

          def test_open_returns_the_body
            assert_equal("2 + 2", Inline.new.open { "2 + 2" })
          end
        end
      end
    end
  end
end
