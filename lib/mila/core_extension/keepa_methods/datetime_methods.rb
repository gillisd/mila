module Mila
  module CoreExtension
    module KeepaMethods
      # DateTimeMethods are the methods that `using Mila::Refinements::Keepa` adds to `DateTime`.
      #
      # ```
      # using Mila::Refinements::Keepa
      #
      # DateTime.new(2026, 12, 6, 12).to_keepa_minute  # => 8378640
      # DateTime.at_keepa_minute(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
      # ```
      #
      module DateTimeMethods
        # InstanceMethods are the methods added to every `DateTime`.
        #
        # ```
        # DateTime.new(2026, 12, 6, 12).to_keepa_minute # => 8378640
        # ```
        #
        module InstanceMethods
          # Returns the Keepa minute of the date and time.
          #
          # ```
          # DateTime.new(2026, 12, 6, 12).to_keepa_minute # => 8378640
          # DateTime.new(2011, 1, 1).to_keepa_minute      # => 0
          # ```
          def to_keepa_minute
            Mila::Keepa::Epoch.to_keepa_minute(self)
          end
        end

        # ClassMethods are the methods added to `DateTime` itself.
        #
        # ```
        # DateTime.at_keepa_minute(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
        # ```
        #
        module ClassMethods
          # Returns the `DateTime` of a Keepa minute.
          #
          # ```
          # DateTime.at_keepa_minute(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
          # DateTime.at_keepa_minute("0").new_offset       # => #<DateTime: 2011-01-01T00:00:00+00:00 ...>
          # DateTime.at_keepa_minute("0010").new_offset    # => #<DateTime: 2011-01-01T00:10:00+00:00 ...>
          # DateTime.at_keepa_minute(nil)                  # raises ArgumentError
          # DateTime.at_keepa_minute("x")                  # raises ArgumentError
          # ```
          def at_keepa_minute(keepa_minute)
            Mila::Keepa::Epoch.at_keepa_minute(keepa_minute).to_datetime
          end
        end
      end
    end
  end
end
