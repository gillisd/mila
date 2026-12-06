module Mila
  module Refinements
    module String
      refine ::String do
        import_methods Ext::StringMethods
      end
    end
  end
end
