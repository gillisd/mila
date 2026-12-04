module Mila
  module Refinements
    module Keepa
      refine Time do
        import_methods Ext::Keepa::TimeMethods::InstanceMethods
      end

      refine Time.singleton_class do
        import_methods Ext::Keepa::TimeMethods::ClassMethods
      end

      refine DateTime do
        import_methods Ext::Keepa::DateTimeMethods::InstanceMethods
      end

      refine DateTime.singleton_class do
        import_methods Ext::Keepa::DateTimeMethods::ClassMethods
      end
    end
  end
end
