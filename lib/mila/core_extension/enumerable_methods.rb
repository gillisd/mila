module Mila
  module CoreExtension
    # EnumerableMethods are the methods that `using Mila::Refinements::Enumerable` adds to `Enumerable`, and so
    # to arrays, hashes, ranges, sets, enumerators and every other class that includes it.
    #
    # ```
    # using Mila::Refinements::Enumerable
    #
    # [{ name: "David" }, { name: "Rafael" }].pluck(:name) # => ["David", "Rafael"]
    # ```
    #
    module EnumerableMethods
      # Returns `element[key]` for each element, or an array of values per element when given several keys.
      #
      # ```
      # [{ name: "David" }, { name: "Rafael" }].pluck(:name) # => ["David", "Rafael"]
      # [{ id: 1, name: "David" }].pluck(:id, :name)         # => [[1, "David"]]
      # [{ name: "David" }, { age: 9 }].pluck(:name)         # => ["David", nil]
      # [{ name: "David" }].pluck                            # => raises ArgumentError, "pluck needs at least one key"
      # ```
      def pluck(*keys)
        raise ArgumentError, "pluck needs at least one key" if keys.empty?
        return map { it[keys.first] } if keys.one?

        map { |element| keys.map { element[it] } }
      end
    end
  end
end
