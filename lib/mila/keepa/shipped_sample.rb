module Mila
  module Keepa
    # ShippedSample is a value Keepa recorded at a Keepa minute together with a second value,
    # such as a price and its shipping cost.
    #
    # ```
    # price = Mila::Keepa::ShippedSample.new(8_373_840, 1999, 499)
    #
    # price.value         # => 1999
    # price.shipping      # => 499
    # price.timestamp.utc # => 2026-12-03 04:00:00 UTC
    # ```
    #
    class ShippedSample < Data.define(:keepa_minute, :value, :shipping)
      include Timestamped

      # Returns how many numbers of a Keepa history make up one record.
      #
      # ```
      # Mila::Keepa::ShippedSample.slice_size # => 3
      # ```
      def self.slice_size = 3
    end
  end
end
