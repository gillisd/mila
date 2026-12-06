module Mila
  module Ext
    module Keepa
      module TimeMethods
        module InstanceMethods
          def to_kts
            Mila::Keepa::Helper.to_kts(self)
          end
        end

        module ClassMethods
          def at_kts(int)
            Mila::Keepa::Helper.at_kts(int.to_i)
          end
        end
      end
    end
  end
end
