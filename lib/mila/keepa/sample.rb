module Mila
  module Keepa
    # Sample is a value Keepa recorded at a Keepa minute.
    #
    # ```
    # price = Mila::Keepa::Sample.new(8_373_840, 1999)
    #
    # price.keepa_minute  # => 8373840
    # price.value         # => 1999
    # price.timestamp.utc # => 2026-12-03 04:00:00 UTC
    # ```
    #
    class Sample < Data.define(:keepa_minute, :value)
      include Timestamped

      # Returns how many numbers of a Keepa history make up one record.
      #
      # ```
      # Mila::Keepa::Sample.slice_size # => 2
      # ```
      def self.slice_size = 2
    end
  end
end
