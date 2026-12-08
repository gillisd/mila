module Mila
  module Keepa
    # CSV holds the histories found in the `csv` field of a Keepa product.
    #
    # ```
    # csv = Mila::Keepa::CSV.from_keepa([[8_373_840, 1999, 8_373_900, 1899], [8_373_840, 1899], nil, [8_373_840, 1200]])
    #
    # csv.amazon.map(&:value) # => [1999, 1899]
    # csv.new.first           # => #<data Mila::Keepa::Double kts=8373840, value=1899>
    # csv.used.to_a           # => []
    # csv.bsr.first.value     # => 1200
    #
    # Mila::Keepa::CSV.from_keepa(nil).amazon.to_a # => []
    # ```
    #
    class CSV < Data.define(:amazon, :new, :used, :bsr)
      # The history Keepa sends at each index of its `csv` array, and the type of its values.
      #
      # ```
      # Mila::Keepa::CSV::MAPPING[0] # => {name: :amazon, type: Mila::Keepa::Double}
      # Mila::Keepa::CSV::MAPPING[3] # => {name: :bsr, type: Mila::Keepa::Double}
      # ```
      MAPPING = {
        0 => { name: :amazon, type: Double },
        1 => { name: :new, type: Double },
        2 => { name: :used, type: Double },
        3 => { name: :bsr, type: Double },
      }.freeze

      # Builds the histories from the array of arrays Keepa sends.
      #
      # ```
      # csv = Mila::Keepa::CSV.from_keepa([[8_373_840, 1999], [8_373_840, 1899], nil, [8_373_840, 1200]])
      #
      # csv.amazon.first.value      # => 1999
      # csv.used.to_a               # => []
      # csv.bsr.first.timestamp.utc # => 2026-12-03 04:00:00 UTC
      # ```
      def self.from_keepa(arr)
        MAPPING
          .to_h { |index, mapping| [mapping[:name], History.from_keepa(Array(arr)[index], type: mapping[:type])] }
          .then { new(**it) }
      end
    end
  end
end
