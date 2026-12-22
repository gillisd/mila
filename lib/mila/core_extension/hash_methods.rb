module Mila
  module CoreExtension
    # HashMethods are the methods that `using Mila::Refinements::Hash` adds to `Hash`: the key and value
    # transformations, `deep_merge`, `deep_dup` and `reverse_merge` of Active Support, along with `deep_traverse`
    # and the `underscore_keys` and `camelize_keys` families. Where two keys convert to the same key, the later
    # one wins. As with `Hash` itself, a hash whose keys were changed after they went in, before or during a
    # call, must be rehashed first: until then lookups in it are undefined.
    #
    # ```
    # using Mila::Refinements::Hash
    #
    # { "userInfo" => { "firstName" => "Rob" } }.deep_underscore_keys.deep_symbolize_keys
    # # => {user_info: {first_name: "Rob"}}
    #
    # { firstName: 1, first_name: 2 }.underscore_keys # => {first_name: 2}
    #
    # hash = {}
    # hash[:self] = hash
    # hash.deep_dup
    # # => raises Mila::CoreExtension::HashMethods::CycleError,
    # #    "[:self] refers back to a hash or array that contains it"
    # ```
    #
    module HashMethods
      # Returns a new hash with every key converted to a string. Nested hashes are left alone.
      #
      # ```
      # { name: "Rob", age: "28" }.stringify_keys # => {"name" => "Rob", "age" => "28"}
      # ```
      def stringify_keys
        transform_keys(&:to_s)
      end

      # Converts every key to a string in place and returns the hash.
      #
      # ```
      # hash = { name: "Rob" }
      # hash.stringify_keys!
      # hash # => {"name" => "Rob"}
      # ```
      def stringify_keys!
        transform_keys!(&:to_s)
      end

      # Returns a new hash with every key that responds to `to_sym` converted to a symbol. Nested hashes are
      # left alone.
      #
      # ```
      # { "name" => "Rob", 1 => "one" }.symbolize_keys # => {name: "Rob", 1 => "one"}
      # ```
      def symbolize_keys
        transform_keys { Key.symbolize(it) }
      end

      # Converts every key that responds to `to_sym` to a symbol in place and returns the hash.
      #
      # ```
      # hash = { "name" => "Rob" }
      # hash.symbolize_keys!
      # hash # => {name: "Rob"}
      # ```
      def symbolize_keys!
        transform_keys! { Key.symbolize(it) }
      end

      # Returns a new hash with the hash and `other` merged recursively: where both hold a hash under the same
      # key, the two are merged rather than replaced. A block settles the other conflicts, as with `merge`.
      #
      # ```
      # { a: true, b: { c: [1, 2] } }.deep_merge(a: false, b: { x: [3] })       # => {a: false, b: {c: [1, 2], x: [3]}}
      # { a: 1, b: { c: 1 } }.deep_merge(a: 2, b: { c: 2 }) { |_, x, y| x + y } # => {a: 3, b: {c: 3}}
      # ```
      def deep_merge(other, &)
        Argument.verify_hash(other, name: :deep_merge)

        Merge.new(&).merge_copy_of(self, with: other)
      end

      # Merges `other` into the hash recursively, in place, and returns the hash. Nested hashes are replaced by
      # merged copies rather than changed.
      #
      # ```
      # hash = { a: { b: 1 } }
      # hash.deep_merge!(a: { c: 2 })
      # hash # => {a: {b: 1, c: 2}}
      # ```
      def deep_merge!(other, &)
        Argument.verify_hash(other, name: :deep_merge!)

        Merge.new(&).merge_into(self, with: other)
      end

      # Returns a copy of the hash that shares nothing with it: nested hashes, arrays and values are copied too.
      #
      # ```
      # hash = { a: { b: "b" } }
      # copy = hash.deep_dup
      # copy[:a][:c] = "c"
      # hash # => {a: {b: "b"}}
      # ```
      def deep_dup
        DeepCopy.copy(self)
      end

      # Returns `other` merged with the hash, so that `other` supplies defaults and the hash wins.
      #
      # ```
      # { size: 10 }.reverse_merge(size: 25, velocity: 10) # => {size: 10, velocity: 10}
      # ```
      def reverse_merge(other)
        Argument.verify_hash(other, name: :reverse_merge)

        other.merge(self)
      end

      # Does `reverse_merge` in place and returns the hash, so the keys of `other` come first and the hash takes
      # the default of `other`, as in Active Support.
      #
      # ```
      # options = { size: 10 }
      # options.reverse_merge!(size: 25, velocity: 10)
      # options          # => {size: 10, velocity: 10}
      #
      # counts = { a: 1 }
      # counts.reverse_merge!(Hash.new(0))
      # counts[:missing] # => 0
      # ```
      def reverse_merge!(other)
        Argument.verify_hash(other, name: :reverse_merge!)

        merged = reverse_merge(other)
        replace(merged)
      end

      # Returns a new hash with every key converted by the block, including those of nested hashes and of
      # hashes inside arrays.
      #
      # ```
      # { person: { name: "Rob" } }.deep_transform_keys { it.to_s.upcase } # => {"PERSON" => {"NAME" => "Rob"}}
      # { person: { name: "Rob" } }.deep_transform_keys
      # # => raises ArgumentError, "deep_transform_keys needs a block"
      # ```
      def deep_transform_keys(&)
        raise ArgumentError, "deep_transform_keys needs a block" unless block_given?

        DeepTransform.transform_keys(self, &)
      end

      # Converts every key with the block in place, nested ones included, and returns the hash. Nothing changes
      # when the block raises or a nested hash is frozen. The block must leave what it converts as it found it:
      # otherwise, this raises ArgumentError and changes nothing itself. Unlike with `deep_transform_keys`, a
      # hash that compares keys by identity still does afterwards.
      #
      # ```
      # hash = { person: { name: "Rob" } }
      # hash.deep_transform_keys!(&:to_s)
      # hash # => {"person" => {"name" => "Rob"}}
      # ```
      def deep_transform_keys!(&)
        raise ArgumentError, "deep_transform_keys! needs a block" unless block_given?

        DeepTransform.transform_keys!(self, &)
      end

      # Returns a new hash with every leaf value converted by the block, including those inside nested hashes
      # and arrays.
      #
      # ```
      # { person: { name: "Rob", tags: ["a"] } }.deep_transform_values(&:upcase)
      # # => {person: {name: "ROB", tags: ["A"]}}
      # ```
      def deep_transform_values(&)
        raise ArgumentError, "deep_transform_values needs a block" unless block_given?

        DeepTransform.transform_values(self, &)
      end

      # Converts every leaf value with the block in place, nested ones included, and returns the hash. Nothing
      # changes when the block raises or a nested hash or array is frozen. The block must leave what it converts
      # as it found it: otherwise, this raises ArgumentError and changes nothing itself.
      #
      # ```
      # hash = { person: { name: "Rob" } }
      # hash.deep_transform_values!(&:upcase)
      # hash # => {person: {name: "ROB"}}
      # ```
      def deep_transform_values!(&)
        raise ArgumentError, "deep_transform_values! needs a block" unless block_given?

        DeepTransform.transform_values!(self, &)
      end

      # Returns a new hash with every key that responds to `to_sym` converted to a symbol, nested ones included.
      #
      # ```
      # { "person" => { "name" => "Rob" } }.deep_symbolize_keys # => {person: {name: "Rob"}}
      # ```
      def deep_symbolize_keys
        deep_transform_keys { Key.symbolize(it) }
      end

      # Converts every key that responds to `to_sym` to a symbol in place, nested ones included, and returns
      # the hash.
      #
      # ```
      # hash = { "person" => { "name" => "Rob" } }
      # hash.deep_symbolize_keys!
      # hash # => {person: {name: "Rob"}}
      # ```
      def deep_symbolize_keys!
        deep_transform_keys! { Key.symbolize(it) }
      end

      # Returns a new hash with every key converted to a string, nested ones included.
      #
      # ```
      # { person: { name: "Rob" } }.deep_stringify_keys # => {"person" => {"name" => "Rob"}}
      # ```
      def deep_stringify_keys
        deep_transform_keys(&:to_s)
      end

      # Converts every key to a string in place, nested ones included, and returns the hash.
      #
      # ```
      # hash = { person: { name: "Rob" } }
      # hash.deep_stringify_keys!
      # hash # => {"person" => {"name" => "Rob"}}
      # ```
      def deep_stringify_keys!
        deep_transform_keys!(&:to_s)
      end

      # Yields the key, value, path and parent of every entry of the hash and of every hash and array inside
      # it, depth first and parents first. The key of an array entry is its index, and each path is a new array.
      # A value the block puts in `parent[key]` is the one walked next, and an entry the block removes from a hash
      # is skipped; arrays are walked by position. Returns the hash, or an enumerator without a block.
      #
      # ```
      # { person: { tags: ["a"] } }.deep_traverse { |key, value, path, parent| p [key, value, path] }
      # # [:person, {tags: ["a"]}, [:person]]
      # # [:tags, ["a"], [:person, :tags]]
      # # [0, "a", [:person, :tags, 0]]
      #
      # { a: { b: 1 } }.deep_traverse.map { |_, _, path, _| path } # => [[:a], [:a, :b]]
      #
      # hash = { a: { b: 1 } }
      # hash.deep_traverse { |key, _, _, parent| parent[key] = { c: 2 } if key == :a }
      # hash # => {a: {c: 2}}, after walking [:a] and [:a, :c]
      # ```
      def deep_traverse(&block)
        return DeepWalk.enumerate(self) unless block

        DeepWalk.traverse(self, &block)
        self
      end

      # Returns a new hash with its string and symbol keys in snake case. Nested hashes are left alone.
      #
      # ```
      # { firstName: "Rob", "lastName" => "X", 1 => "one" }.underscore_keys
      # # => {first_name: "Rob", "last_name" => "X", 1 => "one"}
      # ```
      def underscore_keys
        transform_keys { Key.underscore(it) }
      end

      # Converts the string and symbol keys to snake case in place and returns the hash.
      #
      # ```
      # hash = { firstName: "Rob" }
      # hash.underscore_keys!
      # hash # => {first_name: "Rob"}
      # ```
      def underscore_keys!
        transform_keys! { Key.underscore(it) }
      end

      # Returns a new hash with its string and symbol keys in upper camel case, or in lower camel case when
      # `first_letter` is `:lower`. Nested hashes are left alone.
      #
      # ```
      # { first_name: "Rob" }.camelize_keys                       # => {FirstName: "Rob"}
      # { first_name: "Rob" }.camelize_keys(first_letter: :lower) # => {firstName: "Rob"}
      # ```
      def camelize_keys(first_letter: :upper)
        Key.verify_first_letter(first_letter)
        transform_keys { Key.camelize(it, first_letter:) }
      end

      # Converts the string and symbol keys to upper camel case in place, or to lower camel case when
      # `first_letter` is `:lower`, and returns the hash.
      #
      # ```
      # hash = { first_name: "Rob" }
      # hash.camelize_keys!(first_letter: :lower)
      # hash # => {firstName: "Rob"}
      # ```
      def camelize_keys!(first_letter: :upper)
        Key.verify_first_letter(first_letter)
        transform_keys! { Key.camelize(it, first_letter:) }
      end

      # Returns a new hash with its string and symbol keys in snake case, nested ones included.
      #
      # ```
      # { userInfo: { firstName: "Rob" } }.deep_underscore_keys # => {user_info: {first_name: "Rob"}}
      # ```
      def deep_underscore_keys
        deep_transform_keys { Key.underscore(it) }
      end

      # Converts the string and symbol keys to snake case in place, nested ones included, and returns the hash.
      #
      # ```
      # hash = { userInfo: { firstName: "Rob" } }
      # hash.deep_underscore_keys!
      # hash # => {user_info: {first_name: "Rob"}}
      # ```
      def deep_underscore_keys!
        deep_transform_keys! { Key.underscore(it) }
      end

      # Returns a new hash with its string and symbol keys in upper camel case, or in lower camel case when
      # `first_letter` is `:lower`, nested ones included.
      #
      # ```
      # { user_info: { first_name: "Rob" } }.deep_camelize_keys # => {UserInfo: {FirstName: "Rob"}}
      # { user_info: { first_name: "Rob" } }.deep_camelize_keys(first_letter: :lower)
      # # => {userInfo: {firstName: "Rob"}}
      # ```
      def deep_camelize_keys(first_letter: :upper)
        Key.verify_first_letter(first_letter)
        deep_transform_keys { Key.camelize(it, first_letter:) }
      end

      # Converts the string and symbol keys to upper camel case in place, or to lower camel case when
      # `first_letter` is `:lower`, nested ones included, and returns the hash.
      #
      # ```
      # hash = { user_info: { first_name: "Rob" } }
      # hash.deep_camelize_keys!(first_letter: :lower)
      # hash # => {userInfo: {firstName: "Rob"}}
      # ```
      def deep_camelize_keys!(first_letter: :upper)
        Key.verify_first_letter(first_letter)
        deep_transform_keys! { Key.camelize(it, first_letter:) }
      end
    end
  end
end
