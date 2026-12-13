require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class ShallowKeysTest < ::Minitest::Test
        parallelize_me!

        include Support::HashFixtures

        using Refinements::Hash

        def test_symbolize_keys_from_symbols
          assert_equal @symbols, @symbols.symbolize_keys
        end

        def test_symbolize_keys_from_strings
          assert_equal @symbols, @strings.symbolize_keys
        end

        def test_symbolize_keys_from_mixed
          assert_equal @symbols, @mixed.symbolize_keys
        end

        def test_symbolize_keys_does_not_mutate
          copy = @mixed.dup
          copy.symbolize_keys

          assert_equal @mixed, copy
        end

        def test_symbolize_keys_leaves_nested_keys_alone
          assert_equal({ a: { "b" => 1 } }, { "a" => { "b" => 1 } }.symbolize_keys)
        end

        def test_symbolize_keys_bang_from_symbols
          assert_equal @symbols, @symbols.dup.symbolize_keys!
        end

        def test_symbolize_keys_bang_from_strings
          assert_equal @symbols, @strings.dup.symbolize_keys!
        end

        def test_symbolize_keys_bang_from_mixed
          assert_equal @symbols, @mixed.dup.symbolize_keys!
        end

        def test_symbolize_keys_preserves_keys_that_cant_be_symbolized
          assert_equal @illegal_symbols, @illegal_symbols.symbolize_keys
        end

        def test_symbolize_keys_bang_preserves_keys_that_cant_be_symbolized
          assert_equal @illegal_symbols, @illegal_symbols.dup.symbolize_keys!
        end

        def test_symbolize_keys_preserves_integer_keys
          assert_equal @integers, @integers.symbolize_keys
        end

        def test_symbolize_keys_bang_preserves_integer_keys
          assert_equal @integers, @integers.dup.symbolize_keys!
        end

        def test_stringify_keys_from_symbols
          assert_equal @strings, @symbols.stringify_keys
        end

        def test_stringify_keys_from_strings
          assert_equal @strings, @strings.stringify_keys
        end

        def test_stringify_keys_from_mixed
          assert_equal @strings, @mixed.stringify_keys
        end

        def test_stringify_keys_does_not_mutate
          copy = @mixed.dup
          copy.stringify_keys

          assert_equal @mixed, copy
        end

        def test_stringify_keys_bang_from_symbols
          assert_equal @strings, @symbols.dup.stringify_keys!
        end

        def test_stringify_keys_bang_from_strings
          assert_equal @strings, @strings.dup.stringify_keys!
        end

        def test_stringify_keys_bang_from_mixed
          assert_equal @strings, @mixed.dup.stringify_keys!
        end

        def test_stringify_keys_bang_mutates_the_receiver
          copy = @mixed.dup
          copy.stringify_keys!

          assert_equal @strings, copy
        end

        def test_stringify_keys_bang_leaves_the_original_of_a_copy_alone
          @mixed.dup.stringify_keys!

          assert_equal({ :a => 1, "b" => 2 }, @mixed)
        end

        def test_symbolize_keys_bang_leaves_the_original_of_a_copy_alone
          @mixed.dup.symbolize_keys!

          assert_equal({ :a => 1, "b" => 2 }, @mixed)
        end

        def test_symbolize_keys_bang_mutates_the_receiver
          copy = @mixed.dup
          copy.symbolize_keys!

          assert_equal @symbols, copy
        end
      end
    end
  end
end
