module Mila
  module Keepa
    module Helper
      KEEPA_EPOCH = 21_564_000

      module_function

      def timelike_to_kts(timelike)
        (timelike.to_time.to_i / 60) - KEEPA_EPOCH
      end

      def kts_to_time(keepa_timestamp)
        keepa_start_minute = KEEPA_EPOCH
        Time.at((keepa_timestamp + keepa_start_minute) * 60)
      end
    end
  end
end
