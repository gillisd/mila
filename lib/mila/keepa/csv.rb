module Mila
  module Keepa
    class Triple < Data.define(:kts, :value, :aux_value)
      def self.slice_size = 3
    end

    class Double < Data.define(:kts, :value)
      def self.slice_size = 2

      def timestamp; end
    end

    class Series < Data.define(:records)
    end

    class CSV < Data.define(:amazon, :new, :used, :bsr)
      MAPPING = {
        0 => { name: :amazon, type: Double },
        1 => { name: :new, type: Double },
        2 => { name: :used, type: Double },
        3 => { name: :bsr, type: Double },
      }.freeze

      def self.from_keepa(arr)
        arr
          .map
          .with_index { |row, index|
            MAPPING
              .dig(index, :type)
              .then { |type|
                row
                  .each_slice(type.slice_size)
                  .map { type.new(*it) }
              }
          }
      end
    end
  end
end
