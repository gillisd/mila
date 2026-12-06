module Mila
  module Ext
    # PathnameMethods are the methods that `using Mila::Refinements::Pathname` adds to `Pathname`.
    #
    # ```
    # using Mila::Refinements::Pathname
    #
    # Pathname.home # => #<Pathname:/home/david>
    # ```
    #
    module PathnameMethods
      module InstanceMethods
        # Returns the pathname itself, so that strings and pathnames can be treated alike.
        #
        # ```
        # Pathname("lib").to_pathname # => #<Pathname:lib>
        # ```
        def to_pathname
          self
        end
      end

      module ClassMethods
        # Returns the home directory of the current user.
        #
        # ```
        # Pathname.home                 # => #<Pathname:/home/david>
        # Pathname.home.join(".config") # => #<Pathname:/home/david/.config>
        # ```
        def home
          Pathname(Dir.home.to_s)
        end
      end
    end
  end
end
