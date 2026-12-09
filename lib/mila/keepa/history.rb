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
    # history.first                 # => #<data Mila::Keepa::Sample keepa_minute=8373840, value=1999>
    # ```
    #
    class History < Data.define(:samples)
      include Enumerable

      # Builds a history from the flat array Keepa sends.
      #
      # ```
      # Mila::Keepa::History.from_keepa([8_373_840, 1999, 8_373_900, 1899]).map(&:value) # => [1999, 1899]
      # Mila::Keepa::History.from_keepa(nil).to_a                                        # => []
      #
      # history = Mila::Keepa::History.from_keepa([8_373_840, 1999, 499], sample_class: Mila::Keepa::ShippedSample)
      #
      # history.first # => #<data Mila::Keepa::ShippedSample keepa_minute=8373840, value=1999, shipping=499>
      #
      # Mila::Keepa::History.from_keepa([8_373_840, 1999, 8_373_900])
      # # => raises Mila::Keepa::Error: Keepa history of 3 numbers does not divide into records of 2
      # ```
      def self.from_keepa(row, sample_class: Sample)
        check_row(row, sample_class:)
          .each_slice(sample_class.slice_size)
          .map { sample_class.new(*it) }
          .then { new(samples: it) }
      end

      def self.check_row(row, sample_class:)
        unless sample_class.respond_to?(:slice_size)
          raise ArgumentError, "sample_class must give a slice_size, not #{sample_class.inspect}"
        end
        raise Error, "Keepa history must be a list of numbers, not #{row.inspect}" unless row in nil | ::Array

        numbers = Array(row)
        return numbers if (numbers.size % sample_class.slice_size).zero?

        raise Error, "Keepa history of #{numbers.size} numbers " \
                     "does not divide into records of #{sample_class.slice_size}"
      end

      private_class_method :check_row

      # Calls the block with every record, in the order Keepa sent them.
      #
      # ```
      # history.each { puts it.value }
      # # 1999
      # # 1899
      # ```
      def each(&)
        samples.each(&)
      end
    end
  end
end
