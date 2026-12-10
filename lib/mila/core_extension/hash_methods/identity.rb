module Mila
  module CoreExtension
    module HashMethods
      # Identity records which objects every hash and array inside an object holds, in order, so a bang
      # transform can tell whether its block changed any of them. It compares object ids and never calls `==`.
      #
      # ```
      # hash = { a: [1] }
      # recorded = Identity.record(hash)
      # Identity.verify_unchanged(recorded) # => nil
      # hash[:a] << 2
      # Identity.verify_unchanged(recorded) # raises ArgumentError
      # ```
      #
      module Identity
        # Returns, for every hash and array inside the object, the ids of its keys and values in order.
        #
        # ```
        # Identity.record({ a: 1 }).size # => 1
        # ```
        def self.record(object)
          Branch.list_from(object).each_with_object({}.compare_by_identity) do |branch, recorded|
            recorded[branch] = list_ids(branch)
          end
        end

        # Raises ArgumentError unless every hash and array still holds what `record` found in it.
        #
        # ```
        # Identity.verify_unchanged(Identity.record({ a: 1 })) # => nil
        # ```
        def self.verify_unchanged(recorded)
          unchanged = recorded.all? { |branch, ids| list_ids(branch) == ids }
          raise ArgumentError, "the block changed a hash or array it is transforming" unless unchanged
        end

        def self.list_ids(branch)
          case branch
          when ::Hash then branch.keys.map!(&:__id__).concat(branch.values.map!(&:__id__))
          else branch.map(&:__id__)
          end
        end
        private_class_method :list_ids
      end
    end
  end
end
