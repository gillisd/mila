module Support
  module HashFixtures
    class SubclassedHash < ::Hash; end

    class TaggedHash < ::Hash
      attr_reader :tag

      def initialize(tag)
        @tag = tag
        super()
      end
    end

    def setup
      assign_flat
      assign_nested
      assign_unsymbolizable
      assign_arrays
    end

    private

    def assign_flat
      @strings = { "a" => 1, "b" => 2 }
      @symbols = { a: 1, b: 2 }
      @mixed = { :a => 1, "b" => 2 }
    end

    def assign_nested
      @nested_strings = { "a" => { "b" => { "c" => 3 } } }
      @nested_symbols = { a: { b: { c: 3 } } }
      @nested_mixed = { "a" => { b: { "c" => 3 } } }
      @nested_upcase_strings = { "A" => { "B" => { "C" => 3 } } }
    end

    def assign_unsymbolizable
      @integers = { 0 => 1, 1 => 2 }
      @nested_integers = { 0 => { 1 => { 2 => 3 } } }
      @illegal_symbols = { [] => 3 }
      @nested_illegal_symbols = { [] => { [] => 3 } }
    end

    def assign_arrays
      @string_array_of_hashes = { "a" => [{ "b" => 2 }, { "c" => 3 }, 4] }
      @symbol_array_of_hashes = { a: [{ b: 2 }, { c: 3 }, 4] }
      @mixed_array_of_hashes = { a: [{ b: 2 }, { "c" => 3 }, 4] }
      @upcase_array_of_hashes = { "A" => [{ "B" => 2 }, { "C" => 3 }, 4] }
    end
  end
end
