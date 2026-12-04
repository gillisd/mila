# frozen_string_literal: true

module Mila
  module Keepa
    class Triple < Data.define(:kts, :value, :aux_value)

    end

    class Double < Data.define(:kts, :value)
      def timestamp

      end

    end

    class Series < Data.define(:records)
    end

    class CSV < Data.define(:amazon, :new, :used, :bsr)
      def self.from_keepa(arr)
        arr => [amazon, new, used, bsr]
        [amazon, new, used, bsr]
          .map {
            it
              .each_slice(2)
              .map { |kts, value| Double[kts:, value:] }
          }
      end
    end
  end
end
