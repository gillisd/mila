module Mila
  module CoreExtension
    module HashMethods
      # Key converts a hash key. `underscore` and `camelize` give back the same kind of key: symbols stay symbols,
      # strings stay strings, and any other key comes back untouched. `symbolize` makes a symbol of any key that
      # can be one.
      #
      # ```
      # Key.underscore(:firstName)   # => :first_name
      # Key.camelize("first_name")   # => "FirstName"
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

        # Returns the key in upper camel case, or in lower camel case when `first_letter` is `:lower`.
        #
        # ```
        # Key.camelize(:first_name)                       # => :FirstName
        # Key.camelize("first_name", first_letter: :lower) # => "firstName"
        # ```
        def self.camelize(key, first_letter: :upper)
          verify_first_letter(first_letter)
          convert(key) { Inflection.camelize(it, first_letter:) }
        end

        # Raises ArgumentError unless `first_letter` is `:upper` or `:lower`, for callers that must check it
        # before they have a key to camelize.
        #
        # ```
        # Key.verify_first_letter(:lower)  # => nil
        # Key.verify_first_letter(:middle) # raises ArgumentError
        # ```
        def self.verify_first_letter(first_letter)
          Inflection.verify_first_letter(first_letter)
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
