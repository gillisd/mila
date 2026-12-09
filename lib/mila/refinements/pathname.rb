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
    # See Mila::CoreExtension::PathnameMethods.
    module Pathname
      refine ::Pathname do
        import_methods CoreExtension::PathnameMethods::InstanceMethods
      end

      refine ::Pathname.singleton_class do
        import_methods CoreExtension::PathnameMethods::ClassMethods
      end
    end
  end
end
