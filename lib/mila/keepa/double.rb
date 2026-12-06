module Mila
  module Keepa
    class Double < Data.define(:kts, :value)
      include Timestamped

      def self.slice_size = 2
    end
  end
end
