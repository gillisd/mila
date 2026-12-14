module Mila
  module CoreExtension
    module HashMethods
      # Raised by the `deep_` methods for a hash or array that contains itself, which they would follow forever.
      #
      # ```
      # using Mila::Refinements::Hash
      #
      # hash = {}
      # hash[:self] = hash
      # hash.deep_dup
      # # raises Mila::CoreExtension::HashMethods::CycleError: [:self] refers back to a hash or array that contains it
      #
      # Mila::CoreExtension::HashMethods::CycleError.superclass # => Mila::Error
      # ```
      #
      class CycleError < Mila::Error
      end
    end
  end
end
