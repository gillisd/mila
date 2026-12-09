require "time"
require_relative "../../test_helper"

module Mila
  module Refinements
    module KeepaTest
      class TimeTest < ::Minitest::Test
        include Support::Rescue

        using Keepa

        def subject
          ::Time.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4_891_940, subject.to_kts
        end

        def test_self_at_kts
          assert_equal subject, Time.at_kts(4_891_940)
        end

        def test_self_at_kts_reads_zero_padded_text_as_decimal
          assert_equal Time.at_kts(10), Time.at_kts("0010")
        end

        def test_self_at_kts_rejects_nil
          assert_kind_of(ArgumentError, error_from { Time.at_kts(nil) })
        end

        def test_self_at_kts_rejects_text
          assert_kind_of(ArgumentError, error_from { Time.at_kts("x") })
        end
      end

      class DateTimeTest < ::Minitest::Test
        include Support::Rescue

        using Keepa

        def subject
          ::DateTime.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4_891_940, subject.to_kts
        end

        def test_self_at_kts
          assert_equal subject, DateTime.at_kts(4_891_940)
        end

        def test_self_at_kts_reads_zero_padded_text_as_decimal
          assert_equal DateTime.at_kts(10), DateTime.at_kts("0010")
        end

        def test_self_at_kts_rejects_nil
          assert_kind_of(ArgumentError, error_from { DateTime.at_kts(nil) })
        end

        def test_self_at_kts_rejects_text
          assert_kind_of(ArgumentError, error_from { DateTime.at_kts("x") })
        end
      end
    end
  end
end
