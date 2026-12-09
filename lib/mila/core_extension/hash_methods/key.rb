module Mila
  module CoreExtension
    module HashMethods
      # Key converts a hash key and gives it back as the same kind of key: symbols stay symbols, strings stay
      # strings, and any other key comes back untouched.
      #
      # ```
      # Key.underscore(:firstName)   # => :first_name
      # Key.camelize("first_name")   # => "firstName"
      # Key.symbolize("first_name")  # => :first_name
      # Key.underscore(1)            # => 1
      # ```
      #
      module Key
        # Returns the key as a symbol when it responds to `to_sym`, and untouched otherwise.
        #
        # ```
        # Key.symbolize("name") # => :name
        # Key.symbolize(1)      # => 1
        # ```
        def self.symbolize(key)
          key.respond_to?(:to_sym) ? key.to_sym : key
        end

        # Returns the key in snake case.
        #
        # ```
        # Key.underscore(:firstName)  # => :first_name
        # Key.underscore("lastName")  # => "last_name"
        # ```
        def self.underscore(key)
          convert(key) { Inflection.underscore(it) }
        end

        # Returns the key in lower camel case, or in upper camel case when `first_letter` is `:upper`.
        #
        # ```
        # Key.camelize(:first_name)                       # => :firstName
        # Key.camelize("first_name", first_letter: :upper) # => "FirstName"
        # ```
        def self.camelize(key, first_letter: :lower)
          convert(key) { Inflection.camelize(it, first_letter:) }
        end

        def self.convert(key)
          case key
          when Symbol then yield(key.name).to_sym
          when String then yield(key)
          else key
          end
        end
        private_class_method :convert
      end
    end
  end
end
