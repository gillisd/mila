module Mila
  module Refinements
    module JSON
      refine ::JSON.singleton_class do
        import_methods Ext::JSONMethods
      end
    end
  end
end
