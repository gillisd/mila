module Mila
  module Keepa
    ##
    # The histories found in the +csv+ field of a Keepa product.
    class CSV < Data.define(:amazon, :new, :used, :bsr)
      MAPPING = {
        0 => { name: :amazon, type: Double },
        1 => { name: :new, type: Double },
        2 => { name: :used, type: Double },
        3 => { name: :bsr, type: Double },
      }.freeze

      def self.from_keepa(arr)
        MAPPING
          .to_h { |index, mapping| [mapping[:name], History.from_keepa(arr[index], type: mapping[:type])] }
          .then { new(**it) }
      end
    end
  end
end
