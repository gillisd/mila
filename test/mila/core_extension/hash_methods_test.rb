require_relative "../../test_helper"

module Mila
  module CoreExtension
    class HashMethodsTest < ::Minitest::Test
      parallelize_me!

      using Refinements::Hash

      def test_methods_are_file_scoped
        assert_empty(HashMethods.instance_methods & ::Hash.instance_methods)
      end
    end
  end
end
