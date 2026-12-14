require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class DeepSymbolizeKeysTest < ::Minitest::Test
        parallelize_me!

        include Support::HashFixtures

        using Refinements::Hash

        def test_deep_symbolize_keys_from_symbols
          assert_equal @nested_symbols, @nested_symbols.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_from_strings
          assert_equal @nested_symbols, @nested_strings.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_from_mixed
          assert_equal @nested_symbols, @nested_mixed.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_in_arrays_of_string_hashes
          assert_equal @symbol_array_of_hashes, @string_array_of_hashes.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_in_arrays_of_symbol_hashes
          assert_equal @symbol_array_of_hashes, @symbol_array_of_hashes.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_in_arrays_of_mixed_hashes
          assert_equal @symbol_array_of_hashes, @mixed_array_of_hashes.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_does_not_mutate
          copy = @nested_mixed.deep_dup
          copy.deep_symbolize_keys

          assert_equal @nested_mixed, copy
        end

        def test_deep_symbolize_keys_preserves_keys_that_cant_be_symbolized
          assert_equal @nested_illegal_symbols, @nested_illegal_symbols.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_preserves_integer_keys
          assert_equal @nested_integers, @nested_integers.deep_symbolize_keys
        end

        def test_deep_symbolize_keys_bang_from_symbols
          assert_equal @nested_symbols, @nested_symbols.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_from_strings
          assert_equal @nested_symbols, @nested_strings.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_from_mixed
          assert_equal @nested_symbols, @nested_mixed.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_in_arrays_of_string_hashes
          assert_equal @symbol_array_of_hashes, @string_array_of_hashes.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_in_arrays_of_symbol_hashes
          assert_equal @symbol_array_of_hashes, @symbol_array_of_hashes.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_in_arrays_of_mixed_hashes
          assert_equal @symbol_array_of_hashes, @mixed_array_of_hashes.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_mutates_the_receiver
          copy = @nested_mixed.deep_dup
          copy.deep_symbolize_keys!

          assert_equal @nested_symbols, copy
        end

        def test_deep_symbolize_keys_bang_leaves_the_original_of_a_copy_alone
          @nested_mixed.deep_dup.deep_symbolize_keys!

          assert_equal({ "a" => { b: { "c" => 3 } } }, @nested_mixed)
        end

        def test_deep_symbolize_keys_bang_preserves_keys_that_cant_be_symbolized
          assert_equal @nested_illegal_symbols, @nested_illegal_symbols.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_bang_preserves_integer_keys
          assert_equal @nested_integers, @nested_integers.deep_dup.deep_symbolize_keys!
        end

        def test_deep_symbolize_keys_keeps_the_later_of_colliding_keys
          assert_equal({ a: 2 }, { "a" => 1, a: 2 }.deep_symbolize_keys)
        end

        def test_deep_symbolize_keys_bang_keeps_the_later_of_colliding_keys
          assert_equal({ a: 2 }, { "a" => 1, a: 2 }.deep_symbolize_keys!)
        end
      end
    end
  end
end
