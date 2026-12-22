require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class ReverseMergeTest < ::Minitest::Test
        parallelize_me!

        using Refinements::Hash

        def setup
          @defaults = { d: 0, a: "x", b: "y", c: 10 }.freeze
          @options = { a: 1, b: 2 }
          @expected = { d: 0, a: 1, b: 2, c: 10 }
        end

        def test_reverse_merge
          merged = @options.reverse_merge(@defaults)

          assert_equal @expected, merged
        end

        def test_reverse_merge_does_not_mutate
          @options.reverse_merge(@defaults)

          assert_equal({ a: 1, b: 2 }, @options)
        end

        def test_reverse_merge_bang_returns_the_receiver
          returned_hash = @options.reverse_merge!(@defaults)

          assert_same @options, returned_hash
        end

        def test_reverse_merge_bang_replaces_options
          @options.reverse_merge!(@defaults)

          assert_equal @expected, @options
        end

        def test_reverse_merge_bang_orders_keys_defaults_first
          @options.reverse_merge!(@defaults)

          assert_equal @expected.keys, @options.keys
        end

        def test_reverse_merge_takes_default_from_other_hash
          defaults = Hash.new(0)

          assert_equal 0, { a: 1 }.reverse_merge(defaults)[:missing]
        end

        def test_reverse_merge_takes_default_proc_from_other_hash
          assert_empty({ a: 1 }.reverse_merge(Hash.new { |h, k| h[k] = [] })[:missing])
        end

        def test_reverse_merge_bang_takes_default_from_other_hash
          hash = { a: 1 }
          defaults = Hash.new(0)
          hash.reverse_merge!(defaults)

          assert_equal 0, hash[:missing]
        end

        def test_reverse_merge_bang_takes_default_proc_from_other_hash
          hash = { a: 1 }
          hash.reverse_merge!(Hash.new { |h, k| h[k] = [] })

          assert_empty hash[:missing]
        end

        def test_reverse_merge_refuses_nil
          assert_raises(ArgumentError) { {}.reverse_merge(nil) }
        end

        def test_reverse_merge_bang_refuses_nil
          assert_raises(ArgumentError) { {}.reverse_merge!(nil) }
        end

        def test_reverse_merge_refuses_a_basic_object
          assert_raises(ArgumentError) { {}.reverse_merge(BasicObject.new) }
        end

        def test_reverse_merge_bang_refuses_a_basic_object
          assert_raises(ArgumentError) { {}.reverse_merge!(BasicObject.new) }
        end
      end
    end
  end
end
