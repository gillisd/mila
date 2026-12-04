module Mila
  module Ext
    module JSONMethods
      def hparse(*args)
        ::JSON.parse(*args, symbolize_names: true)
      end
    end
  end
end
