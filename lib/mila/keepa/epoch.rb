require "date"

module Mila
  module Keepa
    # Epoch converts between times and Keepa minutes, the minutes since 2011.
    #
    # ```
    # Mila::Keepa::Epoch.to_keepa_minute(Time.utc(2026, 12, 6, 12)) # => 8378640
    # Mila::Keepa::Epoch.at_keepa_minute(8_378_640).utc             # => 2026-12-06 12:00:00 UTC
    # ```
    #
    module Epoch
      # The minutes between the Unix epoch and the Keepa epoch, the first minute of 2011.
      #
      # ```
      # Time.at(Mila::Keepa::Epoch::START_UNIX_MINUTE * 60).utc # => 2011-01-01 00:00:00 UTC
      # ```
      START_UNIX_MINUTE = 21_564_000

      module_function

      # Returns the Keepa minute of anything that responds to `to_time`.
      #
      # ```
      # Mila::Keepa::Epoch.to_keepa_minute(Time.utc(2026, 12, 6, 12))     # => 8378640
      # Mila::Keepa::Epoch.to_keepa_minute(DateTime.new(2026, 12, 6, 12)) # => 8378640
      # Mila::Keepa::Epoch.to_keepa_minute(Time.utc(2011, 1, 1))          # => 0
      # ```
      def to_keepa_minute(timelike)
        unless timelike.respond_to?(:to_time)
          raise ArgumentError, "to_keepa_minute needs a time, not #{timelike.inspect}"
        end

        (timelike.to_time.to_i / 60) - START_UNIX_MINUTE
      end

      # Returns the `Time` of a Keepa minute, given as an Integer or as decimal text.
      #
      # ```
      # Mila::Keepa::Epoch.at_keepa_minute(8_378_640).utc # => 2026-12-06 12:00:00 UTC
      # Mila::Keepa::Epoch.at_keepa_minute("0010").utc    # => 2011-01-01 00:10:00 UTC
      # Mila::Keepa::Epoch.at_keepa_minute(nil)           # raises ArgumentError
      # Mila::Keepa::Epoch.at_keepa_minute("x")           # raises ArgumentError
      # ```
      def at_keepa_minute(keepa_minute)
        minutes = case keepa_minute
                  in ::Integer then keepa_minute
                  in ::String if keepa_minute.match?(/\A-?\d+\z/) then Integer(keepa_minute, 10)
                  else
                    raise ArgumentError, "at_keepa_minute needs a whole number of minutes, not #{keepa_minute.inspect}"
                  end
        Time.at((minutes + START_UNIX_MINUTE) * 60)
      end
    end
  end
end
