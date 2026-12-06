module Mila
  module Keepa
    ##
    # Gives anything recorded at a Keepa timestamp the time it was recorded.
    module Timestamped
      def timestamp
        Helper.at_kts(kts)
      end
    end
  end
end
