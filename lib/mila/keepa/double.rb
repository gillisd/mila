module Mila
  module Keepa
    ##
    # A value Keepa recorded at a point in time.
    class Double < Data.define(:kts, :value)
      include Timestamped

      def self.slice_size = 2
    end
  end
end
