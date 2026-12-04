module Mila
  module Ext
    module Keepa
      module DateTimeMethods
        module InstanceMethods
          def to_kts
            Mila::Keepa::Helper.timelike_to_kts(self)
          end
        end

        module ClassMethods
          def at_kts(int)
            Mila::Keepa::Helper.kts_to_time(int.to_i).to_datetime
          end
        end
      end
    end
  end
end
