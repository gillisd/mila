module Mila
  module CoreExtension
    module HashMethods
      # Argument checks what a HashMethods method was given, for the methods that need a hash.
      #
      # ```
      # Argument.verify_hash({}, name: :deep_merge)  # => nil
      # Argument.verify_hash(nil, name: :deep_merge) # raises ArgumentError: deep_merge needs a hash, not nil
      # ```
      #
      module Argument
        # Raises ArgumentError, naming the method, unless the value is a hash. A BasicObject is named too.
        #
        # ```
        # Argument.verify_hash(BasicObject.new, name: :reverse_merge)
        # # raises ArgumentError: reverse_merge needs a hash, not #<BasicObject:0x...>
        # ```
        def self.verify_hash(value, name:)
          case value
          when ::Hash then nil
          else raise ArgumentError, "#{name} needs a hash, not #{describe(value)}"
          end
        end

        def self.describe(value)
          if ::Kernel.instance_method(:respond_to?).bind_call(value, :inspect)
            value.inspect
          else
            ::Kernel.instance_method(:inspect).bind_call(value)
          end
        end
        private_class_method :describe
      end
    end
  end
end
