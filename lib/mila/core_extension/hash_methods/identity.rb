module Mila
  module CoreExtension
    module HashMethods
      # Identity records what every hash and array inside an object holds, so a bang transform can tell whether
      # its block left any of them changed. It keeps the keys and values themselves, in order, along with how each
      # hash compares keys and its default, and compares them with `equal?`, never `==`.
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
        # Returns, for every hash and array inside the object, what it holds now.
        #
        # ```
        # Identity.record({ a: 1 }).size # => 1
        # ```
        def self.record(object)
          Branch.list_from(object).each_with_object({}.compare_by_identity) do |branch, recorded|
            contents = take_contents(branch)
            recorded[branch] = contents
          end
        end

        # Raises ArgumentError unless every hash and array holds what `record` found in it.
        #
        # ```
        # Identity.verify_unchanged(Identity.record({ a: 1 })) # => nil
        # ```
        def self.verify_unchanged(recorded)
          unchanged = recorded.all? do |branch, contents|
            current = take_contents(branch)
            matches_contents?(current, contents:)
          end
          raise ArgumentError, "the block changed a hash or array it is transforming" unless unchanged
        end

        def self.take_contents(branch)
          case branch
          when ::Hash
            [branch.compare_by_identity?, branch.default_proc, branch.default].concat(branch.keys, branch.values)
          else branch.dup
          end
        end

        def self.matches_contents?(current, contents:)
          current.size == contents.size && current.each_index.all? { current[it].equal?(contents[it]) }
        end
        private_class_method :take_contents, :matches_contents?
      end
    end
  end
end
