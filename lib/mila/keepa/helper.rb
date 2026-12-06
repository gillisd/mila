module Mila
  module Keepa
    ##
    # Conversions between time and Keepa timestamps (kts), which count the
    # minutes since the Keepa epoch.
    module Helper
      KEEPA_EPOCH = 21_564_000

      module_function

      def to_kts(timelike)
        (timelike.to_time.to_i / 60) - KEEPA_EPOCH
      end

      def at_kts(keepa_timestamp)
        Time.at((keepa_timestamp + KEEPA_EPOCH) * 60)
      end
    end
  end
end
