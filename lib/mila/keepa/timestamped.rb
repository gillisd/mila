module Mila
  module Keepa
    module Timestamped
      def timestamp
        Helper.at_kts(kts)
      end
    end
  end
end
