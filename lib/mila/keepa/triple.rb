module Mila
  module Keepa
    ##
    # A value Keepa recorded at a point in time together with an auxiliary
    # value, such as a price and its shipping cost.
    class Triple < Data.define(:kts, :value, :aux_value)
      include Timestamped

      def self.slice_size = 3
    end
  end
end
