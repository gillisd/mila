module Mila
  module Keepa
    # History is an Enumerable of the records Keepa holds for one tracked value.
    #
    # ```
    # history = Mila::Keepa::History.from_keepa([8_373_840, 1999, 8_373_900, 1899])
    #
    # history.count                 # => 2
    # history.map(&:value)          # => [1999, 1899]
    # history.min_by(&:value).value # => 1899
    # history.first                 # => #<data Mila::Keepa::Double kts=8373840, value=1999>
    # ```
    #
    class History < Data.define(:records)
      include Enumerable

      # Builds a history from the flat array Keepa sends.
      #
      # ```
      # Mila::Keepa::History.from_keepa([8_373_840, 1999, 8_373_900, 1899]).map(&:value) # => [1999, 1899]
      # Mila::Keepa::History.from_keepa(nil).to_a                                        # => []
      # ```
      #
      # The `type` is the class of the records.
      #
      # ```
      # history = Mila::Keepa::History.from_keepa([8_373_840, 1999, 499], type: Mila::Keepa::Triple)
      #
      # history.first # => #<data Mila::Keepa::Triple kts=8373840, value=1999, aux_value=499>
      # ```
      def self.from_keepa(row, type: Double)
        Array(row)
          .each_slice(type.slice_size)
          .map { type.new(*it) }
          .then { new(records: it) }
      end

      # Calls the block with every record, oldest first.
      #
      # ```
      # history.each { puts it.value }
      # # 1999
      # # 1899
      # ```
      def each(&)
        records.each(&)
      end
    end
  end
end
