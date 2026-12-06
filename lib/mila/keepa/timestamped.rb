module Mila
  module Keepa
    # Timestamped gives a class with a `kts` the time of that Keepa timestamp.
    #
    # ```
    # Rank = Data.define(:kts, :position) do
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
      # Mila::Keepa::Double.new(8_373_840, 1999).timestamp.utc # => 2026-12-03 04:00:00 UTC
      # ```
      def timestamp
        Helper.at_kts(kts)
      end
    end
  end
end
