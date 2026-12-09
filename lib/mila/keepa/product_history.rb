module Mila
  module Keepa
    # ProductHistory holds the histories found in the `csv` field of a Keepa product.
    #
    # ```
    # history = Mila::Keepa::ProductHistory.from_keepa(
    #   [[8_373_840, 1999, 8_373_900, 1899], [8_373_840, 1899], nil, [8_373_840, 1200]]
    # )
    #
    # history.amazon.map(&:value)    # => [1999, 1899]
    # history.new_offer.first        # => #<data Mila::Keepa::Sample keepa_minute=8373840, value=1899>
    # history.used_offer.to_a        # => []
    # history.sales_rank.first.value # => 1200
    #
    # Mila::Keepa::ProductHistory.from_keepa(nil).amazon.to_a # => []
    # ```
    #
    class ProductHistory < Data.define(:amazon, :new_offer, :used_offer, :sales_rank)
      # The index of each history in the `csv` array Keepa sends.
      #
      # ```
      # Mila::Keepa::ProductHistory::SERIES[:amazon]     # => 0
      # Mila::Keepa::ProductHistory::SERIES[:sales_rank] # => 3
      # ```
      SERIES = { amazon: 0, new_offer: 1, used_offer: 2, sales_rank: 3 }.freeze

      # Builds the histories from the array of arrays Keepa sends.
      #
      # ```
      # history = Mila::Keepa::ProductHistory.from_keepa([[8_373_840, 1999], [8_373_840, 1899], nil, [8_373_840, 1200]])
      #
      # history.amazon.first.value             # => 1999
      # history.used_offer.to_a                # => []
      # history.sales_rank.first.timestamp.utc # => 2026-12-03 04:00:00 UTC
      # ```
      def self.from_keepa(arr)
        raise Error, "Keepa csv must be a list of histories, not #{arr.inspect}" unless arr in nil | ::Array

        SERIES
          .transform_values { History.from_keepa(Array(arr)[it]) }
          .then { new(**it) }
      end
    end
  end
end
