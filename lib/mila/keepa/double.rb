module Mila
  module Keepa
    # Double is a value Keepa recorded at a Keepa timestamp.
    #
    # ```
    # price = Mila::Keepa::Double.new(8_373_840, 1999)
    #
    # price.kts           # => 8373840
    # price.value         # => 1999
    # price.timestamp.utc # => 2026-12-03 04:00:00 UTC
    # ```
    #
    class Double < Data.define(:kts, :value)
      include Timestamped

      # Returns how many numbers of a Keepa history make up one record.
      #
      # ```
      # Mila::Keepa::Double.slice_size # => 2
      # ```
      def self.slice_size = 2
    end
  end
end
