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
        assert_equal 4_891_940, Epoch.to_keepa_minute(time)
      end

      def test_self_to_kts_of_time_with_only_mila_loaded
        script = "print Mila::Keepa::Epoch.to_keepa_minute(Time.utc(2026, 12, 6, 12))"
        lib_dir = Testing.configuration.lib_dir

        assert_equal "8378640", Shell.capture(RbConfig.ruby, "-I", lib_dir, "-r", "mila", "-e", script)
      end

      def test_self_to_kts_of_datetime
        assert_equal 4_891_940, Epoch.to_keepa_minute(time.to_datetime)
      end

      def test_self_to_kts_of_the_epoch
        epoch = ::Time.utc(2011, 1, 1)

        assert_equal 0, Epoch.to_keepa_minute(epoch)
      end

      def test_self_at_kts
        assert_equal time, Epoch.at_keepa_minute(4_891_940)
      end

      def test_self_at_kts_returns_a_time
        assert_instance_of ::Time, Epoch.at_keepa_minute(0)
      end

      def test_self_at_kts_reads_zero_padded_text_as_decimal
        assert_equal Epoch.at_keepa_minute(10), Epoch.at_keepa_minute("0010")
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
