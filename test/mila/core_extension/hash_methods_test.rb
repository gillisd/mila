require_relative "../../test_helper"

module Mila
  module CoreExtension
    class HashMethodsTest < ::Minitest::Test
      using Refinements::Hash

      def test_methods_are_file_scoped
        assert_empty(HashMethods.instance_methods & ::Hash.instance_methods)
      end

      def test_deep_stringify_keys_is_callable
        assert_equal({ "a" => 1 }, { a: 1 }.deep_stringify_keys)
      end

      def test_deep_transform_values_is_callable
        assert_equal({ a: "1" }, { a: 1 }.deep_transform_values(&:to_s))
      end
    end
  end
end
