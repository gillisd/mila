require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class MergeTest < ::Minitest::Test
        include Support::Rescue

        def test_merge_into_names_the_cycle_for_the_hash_it_is_given
          cyclic = {}
          cyclic[:x] = cyclic

          assert_equal "[:x] refers back to a hash or array that contains it",
                       error_from { Merge.new(cyclic).merge_into(cyclic.dup, with: cyclic) }.message
        end
      end
    end
  end
end
