module Mila
  # Keepa reads the product data of Keepa, the Amazon price tracker.
  #
  # ```
  # csv = Mila::Keepa::CSV.from_keepa([[8_373_840, 1999], nil, nil, nil])
  #
  # csv.amazon.first.value         # => 1999
  # csv.amazon.first.timestamp.utc # => 2026-12-03 04:00:00 UTC
  # ```
  #
  module Keepa
    # Helper converts between times and Keepa timestamps, the minutes since 2011.
    #
    # ```
    # Mila::Keepa::Helper.to_kts(Time.utc(2026, 12, 6, 12)) # => 8378640
    # Mila::Keepa::Helper.at_kts(8_378_640).utc             # => 2026-12-06 12:00:00 UTC
    # ```
    #
    module Helper
      # The minutes between the Unix epoch and the Keepa epoch, the first minute of 2011.
      #
      # ```
      # Time.at(Mila::Keepa::Helper::KEEPA_EPOCH * 60).utc # => 2011-01-01 00:00:00 UTC
      # ```
      KEEPA_EPOCH = 21_564_000

      module_function

      # Returns the Keepa timestamp of anything that responds to `to_time`.
      #
      # ```
      # Mila::Keepa::Helper.to_kts(Time.utc(2026, 12, 6, 12))     # => 8378640
      # Mila::Keepa::Helper.to_kts(DateTime.new(2026, 12, 6, 12)) # => 8378640
      # Mila::Keepa::Helper.to_kts(Time.utc(2011, 1, 1))          # => 0
      # ```
      def to_kts(timelike)
        (timelike.to_time.to_i / 60) - KEEPA_EPOCH
      end

      # Returns the `Time` of a Keepa timestamp.
      #
      # ```
      # Mila::Keepa::Helper.at_kts(8_378_640).utc # => 2026-12-06 12:00:00 UTC
      # Mila::Keepa::Helper.at_kts(0).utc         # => 2011-01-01 00:00:00 UTC
      # ```
      def at_kts(keepa_timestamp)
        Time.at((keepa_timestamp + KEEPA_EPOCH) * 60)
      end
    end
  end
end
