require "date"

module Mila
  module Refinements
    # Adds conversions to and from Keepa minutes to `Time` and `DateTime` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::Keepa
    #
    # Time.utc(2026, 12, 6, 12).to_keepa_minute      # => 8378640
    # Time.at_keepa_minute(8_378_640).utc            # => 2026-12-06 12:00:00 UTC
    # DateTime.new(2026, 12, 6, 12).to_keepa_minute  # => 8378640
    # DateTime.at_keepa_minute(8_378_640).new_offset # => #<DateTime: 2026-12-06T12:00:00+00:00 ...>
    # ```
    #
    # See Mila::CoreExtension::Keepa::TimeMethods and Mila::CoreExtension::Keepa::DateTimeMethods.
    module Keepa
      refine Time do
        import_methods CoreExtension::Keepa::TimeMethods::InstanceMethods
      end

      refine Time.singleton_class do
        import_methods CoreExtension::Keepa::TimeMethods::ClassMethods
      end

      refine DateTime do
        import_methods CoreExtension::Keepa::DateTimeMethods::InstanceMethods
      end

      refine DateTime.singleton_class do
        import_methods CoreExtension::Keepa::DateTimeMethods::ClassMethods
      end
    end
  end
end
