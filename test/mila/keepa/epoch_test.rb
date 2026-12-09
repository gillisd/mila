require "time"
require_relative "../../test_helper"

module Mila
  module Keepa
    class EpochTest < ::Minitest::Test
      include Support::Rescue

      def time
        ::Time.parse("2020-04-20T04:20Z")
      end

      def test_self_to_kts_of_time
        assert_equal 4_891_940, Epoch.to_kts(time)
      end

      def test_self_to_kts_of_time_with_only_mila_loaded
        script = "print Mila::Keepa::Epoch.to_kts(Time.utc(2026, 12, 6, 12))"
        lib_dir = Testing.configuration.lib_dir

        assert_equal "8378640", Shell.capture(RbConfig.ruby, "-I", lib_dir, "-r", "mila", "-e", script)
      end

      def test_self_to_kts_of_datetime
        assert_equal 4_891_940, Epoch.to_kts(time.to_datetime)
      end

      def test_self_to_kts_of_the_epoch
        assert_equal 0, Epoch.to_kts(::Time.utc(2011, 1, 1))
      end

      def test_self_at_kts
        assert_equal time, Epoch.at_kts(4_891_940)
      end

      def test_self_at_kts_returns_a_time
        assert_instance_of ::Time, Epoch.at_kts(0)
      end

      def test_self_at_kts_reads_zero_padded_text_as_decimal
        assert_equal Epoch.at_kts(10), Epoch.at_kts("0010")
      end

      def test_self_at_kts_names_nil
        assert_equal "at_kts needs a whole number of minutes, not nil", error_from { Epoch.at_kts(nil) }.message
      end

      def test_self_at_kts_rejects_a_fraction
        assert_kind_of(ArgumentError, error_from { Epoch.at_kts(1.5) })
      end

      def test_self_to_kts_names_what_is_not_a_time
        assert_equal "to_kts needs a time, not nil", error_from { Epoch.to_kts(nil) }.message
      end

      def test_self_at_kts_rejects_text
        assert_kind_of(ArgumentError, error_from { Epoch.at_kts("x") })
      end
    end
  end
end
