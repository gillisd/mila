require_relative "../../test_helper"

module Mila
  module CSV
    class ItemNestingTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_nested_hash
        assert_equal "id,buyer.name\n1,a\n", { id: 1, buyer: { name: "a" } }.to_csv
      end

      def test_deeply_nested_hash
        assert_equal "a.b.c\n1\n", { a: { b: { c: 1 } } }.to_csv
      end

      def test_array_value
        assert_equal "id,tags\n1,\"[\"\"x\"\",\"\"y\"\"]\"\n", { id: 1, tags: ["x", "y"] }.to_csv
      end

      def test_empty_hash_value
        assert_equal "id,a\n1,{}\n", { id: 1, a: {} }.to_csv
      end

      def test_nested_field_names
        item = Item.new({ id: 1, buyer: { name: "a" } })

        assert_equal [:id, :"buyer.name"], item.field_names
      end

      def test_pick_values_of_nested_hash
        values = Item.new({ id: 1, buyer: { name: "a" } }).pick_values(:"buyer.name", :id)

        assert_equal ["a", 1], values
      end

      def test_nested_field_missing_from_the_first_item_raises
        records = [{ buyer: { name: "a" } }, { buyer: { name: "b", city: "c" } }]

        assert_equal "item {buyer: {name: \"b\", city: \"c\"}} has fields [:\"buyer.city\"] " \
                     "that the first item has no column for",
                     error_from { records.to_csv }.message
      end

      def test_nil_nested_hash_after_a_full_one
        assert_equal "id,buyer.name\n1,a\n2,\n", [{ id: 1, buyer: { name: "a" } }, { id: 2, buyer: nil }].to_csv
      end

      def test_empty_nested_hash_after_a_full_one
        assert_equal "id,buyer.name\n1,a\n2,\n", [{ id: 1, buyer: { name: "a" } }, { id: 2, buyer: {} }].to_csv
      end

      def test_value_in_place_of_a_nested_hash_raises
        assert_equal "item {buyer: \"x\"} has fields [:buyer] that the first item has no column for",
                     error_from { [{ buyer: { name: "a" } }, { buyer: "x" }].to_csv }.message
      end

      def test_hash_that_contains_itself_raises
        cyclic = { a: 1 }
        cyclic[:b] = cyclic

        assert_equal "item nests hashes or arrays more than 100 deep", error_from { cyclic.to_csv }.message
      end

      def test_array_that_contains_itself_raises
        cyclic = [1]
        cyclic << cyclic

        assert_equal "item nests hashes or arrays more than 100 deep", error_from { { a: cyclic }.to_csv }.message
      end

      def test_hash_nested_too_deep_raises
        deep = Array.new(101).inject(1) { |inner, _| { a: inner } }

        assert_equal "item nests hashes or arrays more than 100 deep", error_from { deep.to_csv }.message
      end

      def test_hash_nested_100_deep_writes
        deep = Array.new(100).inject(1) { |inner, _| { a: inner } }

        assert_equal "1\n", deep.to_csv.lines.last
      end

      def test_nested_struct
        assert_equal "id,at.x,at.y\n1,2,3\n", { id: 1, at: Struct.new(:x, :y).new(2, 3) }.to_csv
      end

      def test_set_value
        assert_equal "tags\n\"[\"\"a\"\"]\"\n", { tags: Set["a"] }.to_csv
      end

      def test_value_json_cannot_write_raises
        assert_equal "item {a: [NaN]} cannot be written as JSON: NaN not allowed in JSON",
                     error_from { { a: [Float::NAN] }.to_csv }.message
      end

      def test_literal_braces_after_a_nested_hash_are_kept
        records = [{ buyer: { name: "a" } }, { buyer: "{}" }]

        assert_equal "item {buyer: \"{}\"} has fields [:buyer] that the first item has no column for",
                     error_from { records.to_csv }.message
      end

      def test_nested_field_missing_from_a_later_item
        assert_equal "b.n,b.c\na,x\nb,\n", [{ b: { n: "a", c: "x" } }, { b: { n: "b" } }].to_csv
      end

      def test_frozen_literal_braces_after_a_nested_hash_are_kept
        records = [{ buyer: { name: "a" } }, { buyer: "{}".freeze }]

        assert_equal "item {buyer: \"{}\"} has fields [:buyer] that the first item has no column for",
                     error_from { records.to_csv }.message
      end

      def test_struct_in_an_array_value
        assert_equal "a\n\"[{\"\"x\"\":1}]\"\n", { a: [Struct.new(:x).new(1)] }.to_csv
      end

      def test_struct_in_an_array_row
        assert_equal "a\n\"{\"\"x\"\":1}\"\n", [["a"], [Struct.new(:x).new(1)]].to_csv
      end

      def test_nested_field_names_that_are_not_text_raise
        assert_equal "item {a: {1 => 2}} has field names that are not text: [1]",
                     error_from { { a: { 1 => 2 } }.to_csv }.message
      end

      def test_nested_name_repeating_a_dotted_key_raises
        assert_equal "item {\"a.b\" => 1, a: {b: 2}} has the field name :\"a.b\" more than once",
                     error_from { [{ "a.b" => 1, a: { b: 2 } }].to_csv }.message
      end

      def test_string_and_symbol_keys_of_one_name_raise
        assert_raises(Error) { [{ a: 1, "a" => 2 }].to_csv }
      end

      def test_nested_data_flattens_into_columns
        assert_equal "a.x\n1\n", [{ a: Data.define(:x).new(1) }].to_csv
      end

      def test_data_in_an_array_is_json
        assert_equal "a\n\"[{\"\"x\"\":1}]\"\n", [{ a: [Data.define(:x).new(1)] }].to_csv
      end
    end
  end
end
