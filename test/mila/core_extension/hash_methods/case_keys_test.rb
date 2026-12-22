require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class CaseKeysTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        using Refinements::Hash

        def setup
          @camel = { firstName: "Rob", "lastName" => "X", 3 => { innerKey: [{ deepKey: 1 }] } }
          @snake = { first_name: "Rob", "last_name" => "X", 3 => { inner_key: [{ deep_key: 1 }] } }
        end

        def test_underscore_keys_converts_only_the_root
          expected = { first_name: "Rob", "last_name" => "X", 3 => { innerKey: [{ deepKey: 1 }] } }

          assert_equal expected, @camel.underscore_keys
        end

        def test_camelize_keys_defaults_to_upper_and_converts_only_the_root
          expected = { FirstName: "Rob", "LastName" => "X", 3 => { inner_key: [{ deep_key: 1 }] } }

          assert_equal expected, @snake.camelize_keys
        end

        def test_camelize_keys_with_lower
          expected = { firstName: "Rob", "lastName" => "X", 3 => { inner_key: [{ deep_key: 1 }] } }
          camelized = @snake.camelize_keys(first_letter: :lower)

          assert_equal expected, camelized
        end

        def test_deep_underscore_keys
          assert_equal @snake, @camel.deep_underscore_keys
        end

        def test_deep_camelize_keys_defaults_to_upper
          expected = { FirstName: "Rob", "LastName" => "X", 3 => { InnerKey: [{ DeepKey: 1 }] } }

          assert_equal expected, @snake.deep_camelize_keys
        end

        def test_deep_camelize_keys_with_lower
          camelized = @snake.deep_camelize_keys(first_letter: :lower)

          assert_equal @camel, camelized
        end

        def test_underscore_keys_does_not_mutate
          @camel.underscore_keys

          assert_equal [:firstName, "lastName", 3], @camel.keys
        end

        def test_deep_underscore_keys_does_not_mutate
          @camel.deep_underscore_keys
          nested = @camel[3]

          assert_equal [:innerKey], nested.keys
        end

        def test_camelize_keys_does_not_mutate
          @snake.camelize_keys

          assert_equal [:first_name, "last_name", 3], @snake.keys
        end

        def test_deep_camelize_keys_does_not_mutate
          @snake.deep_camelize_keys
          nested = @snake[3]

          assert_equal [:inner_key], nested.keys
        end

        def test_underscore_keys_bang_returns_the_receiver
          assert_same @camel, @camel.underscore_keys!
        end

        def test_underscore_keys_bang_converts_the_root
          @camel.underscore_keys!

          assert_equal [:first_name, "last_name", 3], @camel.keys
        end

        def test_underscore_keys_bang_leaves_nested_keys_alone
          @camel.underscore_keys!
          nested = @camel[3]

          assert_equal [:innerKey], nested.keys
        end

        def test_camelize_keys_bang_returns_the_receiver
          assert_same @snake, @snake.camelize_keys!
        end

        def test_camelize_keys_bang_converts_the_root
          @snake.camelize_keys!

          assert_equal [:FirstName, "LastName", 3], @snake.keys
        end

        def test_camelize_keys_bang_leaves_nested_keys_alone
          @snake.camelize_keys!
          nested = @snake[3]

          assert_equal [:inner_key], nested.keys
        end

        def test_deep_underscore_keys_bang_returns_the_receiver
          assert_same @camel, @camel.deep_underscore_keys!
        end

        def test_deep_underscore_keys_bang_converts_every_level
          @camel.deep_underscore_keys!

          assert_equal @snake, @camel
        end

        def test_deep_camelize_keys_bang_returns_the_receiver
          assert_same @snake, @snake.deep_camelize_keys!
        end

        def test_deep_camelize_keys_bang_with_lower_converts_every_level
          @snake.deep_camelize_keys!(first_letter: :lower)

          assert_equal @camel, @snake
        end

        def test_deep_camelize_keys_bang_with_lower_returns_the_receiver
          returned_hash = @snake.deep_camelize_keys!(first_letter: :lower)

          assert_same @snake, returned_hash
        end

        def test_deep_camelize_keys_bang_converts_the_root
          @snake.deep_camelize_keys!

          assert_equal [:FirstName, "LastName", 3], @snake.keys
        end

        def test_deep_camelize_keys_bang_converts_nested_keys
          @snake.deep_camelize_keys!
          nested = @snake[3]

          assert_equal [:InnerKey], nested.keys
        end

        def test_camelize_keys_rejects_a_positional_option
          assert_kind_of(ArgumentError, error_from { @snake.camelize_keys(:upper) })
        end

        def test_camelize_keys_rejects_an_invalid_first_letter
          assert_kind_of(ArgumentError, error_from { @snake.camelize_keys(first_letter: :title) })
        end

        def test_deep_camelize_keys_rejects_an_invalid_first_letter
          assert_kind_of(ArgumentError, error_from { @snake.deep_camelize_keys(first_letter: :title) })
        end

        def test_camelize_keys_rejects_a_bad_first_letter_on_an_empty_hash
          assert_kind_of(ArgumentError, error_from { {}.camelize_keys(first_letter: :middle) })
        end

        def test_camelize_keys_rejects_a_bad_first_letter_without_text_keys
          assert_kind_of(ArgumentError, error_from { { 1 => 2 }.camelize_keys!(first_letter: :middle) })
        end

        def test_deep_camelize_keys_rejects_a_bad_first_letter_on_an_empty_hash
          assert_kind_of(ArgumentError, error_from { {}.deep_camelize_keys(first_letter: :middle) })
        end

        def test_deep_camelize_keys_bang_rejects_a_bad_first_letter_on_an_empty_hash
          assert_kind_of(ArgumentError, error_from { {}.deep_camelize_keys!(first_letter: "upper") })
        end
      end
    end
  end
end
