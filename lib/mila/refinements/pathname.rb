module Mila
  module Refinements
    module Pathname
      refine ::Pathname do
        import_methods Ext::PathnameMethods::InstanceMethods
      end

      refine ::Pathname.singleton_class do
        import_methods Ext::PathnameMethods::ClassMethods
      end
    end
  end
end
