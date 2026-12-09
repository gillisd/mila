module Mila
  module Refinements
    # Adds deep merging, copying, traversal and key conversions to `Hash` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::Hash
    #
    # { "firstName" => "Rob" }.symbolize_keys                    # => {firstName: "Rob"}
    # { a: { b: 1 } }.deep_merge(a: { c: 2 })                    # => {a: {b: 1, c: 2}}
    # { userInfo: { firstName: "Rob" } }.deep_underscore_keys      # => {user_info: {first_name: "Rob"}}
    # { user_info: { first_name: "Rob" } }.deep_camelize_keys      # => {userInfo: {firstName: "Rob"}}
    # { size: 10 }.reverse_merge(size: 25, velocity: 10)          # => {size: 10, velocity: 10}
    # { a: { b: 1 } }.deep_traverse.map { |_, _, path, _| path }  # => [[:a], [:a, :b]]
    # ```
    #
    # See Mila::CoreExtension::HashMethods.
    module Hash
      refine ::Hash do
        import_methods CoreExtension::HashMethods
      end
    end
  end
end
