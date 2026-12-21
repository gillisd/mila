module Mila
  module CoreExtension
    # KeepaMethods holds the methods that `using Mila::Refinements::Keepa` adds to `Time` and `DateTime`.
    #
    # ```
    # using Mila::Refinements::Keepa
    #
    # Time.utc(2026, 12, 6, 12).to_keepa_minute     # => 8378640
    # DateTime.new(2026, 12, 6, 12).to_keepa_minute # => 8378640
    # ```
    #
    module KeepaMethods
      # TimeMethods are the methods that `using Mila::Refinements::Keepa` adds to `Time`.
      #
      # ```
      # using Mila::Refinements::Keepa
      #
      # Time.utc(2026, 12, 6, 12).to_keepa_minute # => 8378640
      # Time.at_keepa_minute(8_378_640).utc       # => 2026-12-06 12:00:00 UTC
      # ```
      #
      module TimeMethods
        # InstanceMethods are the methods added to every `Time`.
        #
        # ```
        # Time.utc(2026, 12, 6, 12).to_keepa_minute # => 8378640
        # ```
        #
        module InstanceMethods
          # Returns the Keepa minute of the time.
          #
          # ```
          # Time.utc(2026, 12, 6, 12).to_keepa_minute # => 8378640
          # Time.utc(2011, 1, 1).to_keepa_minute      # => 0
          # ```
          def to_keepa_minute
            Mila::Keepa::Epoch.to_keepa_minute(self)
          end
        end

        # ClassMethods are the methods added to `Time` itself.
        #
        # ```
        # Time.at_keepa_minute(8_378_640).utc # => 2026-12-06 12:00:00 UTC
        # ```
        #
        module ClassMethods
          # Returns the `Time` of a Keepa minute.
          #
          # ```
          # Time.at_keepa_minute(8_378_640).utc # => 2026-12-06 12:00:00 UTC
          # Time.at_keepa_minute("0").utc       # => 2011-01-01 00:00:00 UTC
          # Time.at_keepa_minute("0010").utc    # => 2011-01-01 00:10:00 UTC
          # Time.at_keepa_minute(nil)           # raises ArgumentError
          # Time.at_keepa_minute("x")           # raises ArgumentError
          # ```
          def at_keepa_minute(keepa_minute)
            Mila::Keepa::Epoch.at_keepa_minute(keepa_minute)
          end
        end
      end
    end
  end
end
