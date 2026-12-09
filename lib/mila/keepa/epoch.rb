require "date"

module Mila
  module Keepa
    # Epoch converts between times and Keepa timestamps, the minutes since 2011.
    #
    # ```
    # Mila::Keepa::Epoch.to_kts(Time.utc(2026, 12, 6, 12)) # => 8378640
    # Mila::Keepa::Epoch.at_kts(8_378_640).utc             # => 2026-12-06 12:00:00 UTC
    # ```
    #
    module Epoch
      # The minutes between the Unix epoch and the Keepa epoch, the first minute of 2011.
      #
      # ```
      # Time.at(Mila::Keepa::Epoch::UNIX_MINUTE * 60).utc # => 2011-01-01 00:00:00 UTC
      # ```
      UNIX_MINUTE = 21_564_000

      module_function

      # Returns the Keepa timestamp of anything that responds to `to_time`.
      #
      # ```
      # Mila::Keepa::Epoch.to_kts(Time.utc(2026, 12, 6, 12))     # => 8378640
      # Mila::Keepa::Epoch.to_kts(DateTime.new(2026, 12, 6, 12)) # => 8378640
      # Mila::Keepa::Epoch.to_kts(Time.utc(2011, 1, 1))          # => 0
      # ```
      def to_kts(timelike)
        raise ArgumentError, "to_kts needs a time, not #{timelike.inspect}" unless timelike.respond_to?(:to_time)

        (timelike.to_time.to_i / 60) - UNIX_MINUTE
      end

      # Returns the `Time` of a Keepa timestamp, given as an Integer or as decimal text.
      #
      # ```
      # Mila::Keepa::Epoch.at_kts(8_378_640).utc # => 2026-12-06 12:00:00 UTC
      # Mila::Keepa::Epoch.at_kts("0010").utc    # => 2011-01-01 00:10:00 UTC
      # Mila::Keepa::Epoch.at_kts(nil)           # raises ArgumentError
      # Mila::Keepa::Epoch.at_kts("x")           # raises ArgumentError
      # ```
      def at_kts(kts)
        minutes = case kts
                  in ::Integer then kts
                  in ::String if kts.match?(/\A-?\d+\z/) then Integer(kts, 10)
                  else raise ArgumentError, "at_kts needs a whole number of minutes, not #{kts.inspect}"
                  end
        Time.at((minutes + UNIX_MINUTE) * 60)
      end
    end
  end
end
