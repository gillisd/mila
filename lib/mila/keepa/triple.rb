module Mila
  module Keepa
    # Triple is a value Keepa recorded at a Keepa timestamp together with a second value,
    # such as a price and its shipping cost.
    #
    # ```
    # price = Mila::Keepa::Triple.new(8_373_840, 1999, 499)
    #
    # price.value         # => 1999
    # price.aux_value     # => 499
    # price.timestamp.utc # => 2026-12-03 04:00:00 UTC
    # ```
    #
    class Triple < Data.define(:kts, :value, :aux_value)
      include Timestamped

      # Returns how many numbers of a Keepa history make up one record.
      #
      # ```
      # Mila::Keepa::Triple.slice_size # => 3
      # ```
      def self.slice_size = 3
    end
  end
end
