require "time"
require_relative "../../test_helper"

module Mila
  module Refinements
    module KeepaTest
      class TimeTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        using Keepa

        def subject
          ::Time.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4_891_940, subject.to_keepa_minute
        end

        def test_self_at_kts
          converted_time = Time.at_keepa_minute(4_891_940)

          assert_equal subject, converted_time
        end

        def test_self_at_kts_reads_zero_padded_text_as_decimal
          time_from_number = Time.at_keepa_minute(10)
          time_from_text = Time.at_keepa_minute("0010")

          assert_equal time_from_number, time_from_text
        end

        def test_self_at_kts_rejects_nil
          assert_kind_of(ArgumentError, error_from { Time.at_keepa_minute(nil) })
        end

        def test_self_at_kts_rejects_text
          assert_kind_of(ArgumentError, error_from { Time.at_keepa_minute("x") })
        end
      end

      class DateTimeTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        using Keepa

        def subject
          ::DateTime.parse("2020-04-20T04:20Z")
        end

        def test_to_kts
          assert_equal 4_891_940, subject.to_keepa_minute
        end

        def test_self_at_kts
          converted_datetime = DateTime.at_keepa_minute(4_891_940)

          assert_equal subject, converted_datetime
        end

        def test_self_at_kts_reads_zero_padded_text_as_decimal
          datetime_from_number = DateTime.at_keepa_minute(10)
          datetime_from_text = DateTime.at_keepa_minute("0010")

          assert_equal datetime_from_number, datetime_from_text
        end

        def test_self_at_kts_rejects_nil
          assert_kind_of(ArgumentError, error_from { DateTime.at_keepa_minute(nil) })
        end

        def test_self_at_kts_rejects_text
          assert_kind_of(ArgumentError, error_from { DateTime.at_keepa_minute("x") })
        end
      end
    end
  end
end
