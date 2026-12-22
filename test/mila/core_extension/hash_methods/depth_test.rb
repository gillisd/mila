require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DepthTest < ::Minitest::Test
        using Refinements::Hash

        DEPTH = 1500

        def nest
          Array.new(DEPTH).inject(1) { |inner, _| { a: inner } }
        end

        def test_deep_merge_follows_shared_keys_deep_down
          merged = nest.deep_merge(nest)

          assert_instance_of ::Hash, merged
        end

        def test_deep_transform_values_reaches_deep_down
          converted = nest.deep_transform_values(&:itself)

          assert_instance_of ::Hash, converted
        end

        def test_deep_transform_values_bang_reaches_deep_down
          converted = nest.deep_transform_values!(&:itself)

          assert_instance_of ::Hash, converted
        end

        def test_deep_transform_keys_reaches_deep_down
          converted = nest.deep_transform_keys(&:itself)

          assert_instance_of ::Hash, converted
        end

        def test_deep_traverse_reaches_deep_down
          assert_equal DEPTH, nest.deep_traverse.count
        end

        def test_deep_dup_reaches_deep_down
          assert_instance_of ::Hash, nest.deep_dup
        end
      end
    end
  end
end
