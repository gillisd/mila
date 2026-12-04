module Mila
  module Refinements
    module Keepa
      refine Time do
        import_methods Mila::Keepa::Helper

        def to_kts
          timelike_to_kts(self)
        end
      end

      refine Time.singleton_class do
        import_methods Mila::Keepa::Helper

        def at_kts(int)
          kts_to_time(int.to_i)
        end
      end

      refine DateTime do
        import_methods Mila::Keepa::Helper

        def to_kts
          timelike_to_kts(to_time)
        end
      end

      refine DateTime.singleton_class do
        import_methods Mila::Keepa::Helper

        def at_kts(int)
          kts_to_time(int).to_datetime
        end
      end
    end
  end
end
