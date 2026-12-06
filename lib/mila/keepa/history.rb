module Mila
  module Keepa
    ##
    # The records Keepa holds for one of the values it tracks, oldest first.
    class History < Data.define(:records)
      include Enumerable

      ##
      # Builds a history from the flat +row+ Keepa sends, in which the fields
      # of every record follow each other. A value Keepa does not track is
      # sent as +nil+ and has an empty history.
      def self.from_keepa(row, type: Double)
        Array(row)
          .each_slice(type.slice_size)
          .map { type.new(*it) }
          .then { new(records: it) }
      end

      def each(&)
        records.each(&)
      end
    end
  end
end
