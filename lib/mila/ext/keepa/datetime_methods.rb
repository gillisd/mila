module Mila
  module Ext
    module Keepa
      # DateTimeMethods are the methods that `using Mila::Refinements::Keepa` adds to `DateTime`.
      #
      # ```
      # using Mila::Refinements::Keepa
      #
      # DateTime.new(2026, 12, 6, 12).to_kts  # => 8378640
      # DateTime.at_kts(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
      # ```
      #
      module DateTimeMethods
        # InstanceMethods are the methods added to every `DateTime`.
        #
        # ```
        # DateTime.new(2026, 12, 6, 12).to_kts # => 8378640
        # ```
        #
        module InstanceMethods
          # Returns the Keepa timestamp of the date and time.
          #
          # ```
          # DateTime.new(2026, 12, 6, 12).to_kts # => 8378640
          # DateTime.new(2011, 1, 1).to_kts      # => 0
          # ```
          def to_kts
            Mila::Keepa::Helper.to_kts(self)
          end
        end

        # ClassMethods are the methods added to `DateTime` itself.
        #
        # ```
        # DateTime.at_kts(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
        # ```
        #
        module ClassMethods
          # Returns the `DateTime` of a Keepa timestamp.
          #
          # ```
          # DateTime.at_kts(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
          # DateTime.at_kts("0").new_offset       # => #<DateTime: 2011-01-01T00:00:00+00:00 ...>
          # DateTime.at_kts("0010").new_offset    # => #<DateTime: 2011-01-01T00:10:00+00:00 ...>
          # DateTime.at_kts(nil)                  # raises TypeError
          # DateTime.at_kts("x")                  # raises ArgumentError
          # ```
          def at_kts(int)
            Mila::Keepa::Helper.at_kts(int.is_a?(::String) ? Integer(int, 10) : Integer(int)).to_datetime
          end
        end
      end
    end
  end
end
