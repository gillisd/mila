module Mila
  module Refinements
    # Adds `Pathname.home` and `Pathname#to_pathname` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::Pathname
    #
    # Pathname.home               # => #<Pathname:/home/david>
    # Pathname("lib").to_pathname # => #<Pathname:lib>
    # ```
    #
    # See Mila::Ext::PathnameMethods.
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
