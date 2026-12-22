require "time"
require_relative "../../test_helper"

module Mila
  module Keepa
    class EpochTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      def time
        ::Time.parse("2020-04-20T04:20Z")
      end

      def test_self_to_kts_of_time
        keepa_minute = Epoch.to_keepa_minute(time)

        assert_equal 4_891_940, keepa_minute
      end

      def test_self_to_kts_of_time_with_only_mila_loaded
        script = "print Mila::Keepa::Epoch.to_keepa_minute(Time.utc(2026, 12, 6, 12))"
        lib_dir = Testing.configuration.lib_dir
        output = Shell.capture(RbConfig.ruby, "-I", lib_dir, "-r", "mila", "-e", script)

        assert_equal "8378640", output
      end

      def test_self_to_kts_of_datetime
        keepa_minute = Epoch.to_keepa_minute(time.to_datetime)

        assert_equal 4_891_940, keepa_minute
      end

      def test_self_to_kts_of_the_epoch
        epoch = ::Time.utc(2011, 1, 1)
        keepa_minute = Epoch.to_keepa_minute(epoch)

        assert_equal 0, keepa_minute
      end

      def test_self_at_kts
        converted_time = Epoch.at_keepa_minute(4_891_940)

        assert_equal time, converted_time
      end

      def test_self_at_kts_returns_a_time
        converted_time = Epoch.at_keepa_minute(0)

        assert_instance_of ::Time, converted_time
      end

      def test_self_at_kts_reads_zero_padded_text_as_decimal
        time_from_number = Epoch.at_keepa_minute(10)
        time_from_text = Epoch.at_keepa_minute("0010")

        assert_equal time_from_number, time_from_text
      end

      def test_self_at_kts_names_nil
        assert_equal "at_keepa_minute needs a whole number of minutes, not nil",
                     error_from { Epoch.at_keepa_minute(nil) }.message
      end

      def test_self_at_kts_rejects_a_fraction
        assert_kind_of(ArgumentError, error_from { Epoch.at_keepa_minute(1.5) })
      end

      def test_self_to_kts_names_what_is_not_a_time
        assert_equal "to_keepa_minute needs a time, not nil", error_from { Epoch.to_keepa_minute(nil) }.message
      end

      def test_self_at_kts_rejects_text
        assert_kind_of(ArgumentError, error_from { Epoch.at_keepa_minute("x") })
      end
    end
  end
end
