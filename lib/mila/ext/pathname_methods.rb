module Mila
  module Ext
    module PathnameMethods
      module InstanceMethods
        def to_pathname
          self
        end
      end

      module ClassMethods
        def home
          Pathname(Dir.home.to_s)
        end
      end
    end
  end
end
