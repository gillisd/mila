require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DeepStringifyKeysTest < ::Minitest::Test
        parallelize_me!

        include Support::HashFixtures

        using Refinements::Hash

        def test_deep_stringify_keys_from_symbols
          assert_equal @nested_strings, @nested_symbols.deep_stringify_keys
        end

        def test_deep_stringify_keys_from_strings
          assert_equal @nested_strings, @nested_strings.deep_stringify_keys
        end

        def test_deep_stringify_keys_from_mixed
          assert_equal @nested_strings, @nested_mixed.deep_stringify_keys
        end

        def test_deep_stringify_keys_in_arrays_of_string_hashes
          assert_equal @string_array_of_hashes, @string_array_of_hashes.deep_stringify_keys
        end

        def test_deep_stringify_keys_in_arrays_of_symbol_hashes
          assert_equal @string_array_of_hashes, @symbol_array_of_hashes.deep_stringify_keys
        end

        def test_deep_stringify_keys_in_arrays_of_mixed_hashes
          assert_equal @string_array_of_hashes, @mixed_array_of_hashes.deep_stringify_keys
        end

        def test_deep_stringify_keys_does_not_mutate
          copy = @nested_mixed.deep_dup
          copy.deep_stringify_keys

          assert_equal @nested_mixed, copy
        end

        def test_deep_stringify_keys_bang_from_symbols
          assert_equal @nested_strings, @nested_symbols.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_from_strings
          assert_equal @nested_strings, @nested_strings.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_from_mixed
          assert_equal @nested_strings, @nested_mixed.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_in_arrays_of_string_hashes
          assert_equal @string_array_of_hashes, @string_array_of_hashes.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_in_arrays_of_symbol_hashes
          assert_equal @string_array_of_hashes, @symbol_array_of_hashes.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_in_arrays_of_mixed_hashes
          assert_equal @string_array_of_hashes, @mixed_array_of_hashes.deep_dup.deep_stringify_keys!
        end

        def test_deep_stringify_keys_bang_mutates_the_receiver
          copy = @nested_mixed.deep_dup
          copy.deep_stringify_keys!

          assert_equal @nested_strings, copy
        end

        def test_deep_stringify_keys_bang_leaves_the_original_of_a_copy_alone
          @nested_mixed.deep_dup.deep_stringify_keys!

          assert_equal({ "a" => { b: { "c" => 3 } } }, @nested_mixed)
        end
      end
    end
  end
end
