module Mila
  module Refinements
    # Adds `pluck` to `Enumerable` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::Enumerable
    #
    # [{ name: "David" }, { name: "Rafael" }].pluck(:name) # => ["David", "Rafael"]
    # { a: 1, b: 2 }.pluck(0, 1)                           # => [[:a, 1], [:b, 2]]
    # ```
    #
    # See Mila::CoreExtension::EnumerableMethods.
    module Enumerable
      refine ::Enumerable do
        import_methods CoreExtension::EnumerableMethods
      end
    end
  end
end
