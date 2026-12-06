module Mila
  module Keepa
    class Triple < Data.define(:kts, :value, :aux_value)
      include Timestamped

      def self.slice_size = 3
    end
  end
end
