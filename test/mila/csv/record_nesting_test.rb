require_relative "../../test_helper"

module Mila
  module CSV
    class RecordNestingTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Refinements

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

      def test_nested_column_names
        assert_equal [:id, :"buyer.name"], Record.new({ id: 1, buyer: { name: "a" } }).column_names
      end

      def test_nested_values_at
        assert_equal ["a", 1], Record.new({ id: 1, buyer: { name: "a" } }).values_at(:"buyer.name", :id)
      end

      def test_nested_field_missing_from_the_first_item_raises
        records = [{ buyer: { name: "a" } }, { buyer: { name: "b", city: "c" } }]

        assert_equal "item {buyer: {name: \"b\", city: \"c\"}} has fields [:\"buyer.city\"] " \
                     "that the first item has no column for",
                     error_from { records.to_csv }.message
      end
    end
  end
end
