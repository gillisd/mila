module Mila
  module Ext
    module Keepa
      # TimeMethods are the methods that `using Mila::Refinements::Keepa` adds to `Time`.
      #
      # ```
      # using Mila::Refinements::Keepa
      #
      # Time.utc(2026, 12, 6, 12).to_kts # => 8378640
      # Time.at_kts(8_378_640).utc       # => 2026-12-06 12:00:00 UTC
      # ```
      #
      module TimeMethods
        module InstanceMethods
          # Returns the Keepa timestamp of the time.
          #
          # ```
          # Time.utc(2026, 12, 6, 12).to_kts # => 8378640
          # Time.utc(2011, 1, 1).to_kts      # => 0
          # ```
          def to_kts
            Mila::Keepa::Helper.to_kts(self)
          end
        end

        module ClassMethods
          # Returns the `Time` of a Keepa timestamp.
          #
          # ```
          # Time.at_kts(8_378_640).utc # => 2026-12-06 12:00:00 UTC
          # Time.at_kts("0").utc       # => 2011-01-01 00:00:00 UTC
          # ```
          def at_kts(int)
            Mila::Keepa::Helper.at_kts(int.to_i)
          end
        end
      end
    end
  end
end
