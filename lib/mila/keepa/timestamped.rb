module Mila
  module Keepa
    # Timestamped gives a class with a `keepa_minute` the time of that Keepa minute.
    #
    # ```
    # Rank = Data.define(:keepa_minute, :position) do
    #   include Mila::Keepa::Timestamped
    # end
    #
    # Rank.new(8_373_840, 12).timestamp.utc # => 2026-12-03 04:00:00 UTC
    # ```
    #
    module Timestamped
      # Returns the `Time` the value was recorded at.
      #
      # ```
      # Mila::Keepa::Sample.new(8_373_840, 1999).timestamp.utc # => 2026-12-03 04:00:00 UTC
      # ```
      def timestamp
        Epoch.at_keepa_minute(keepa_minute)
      end
    end
  end
end
