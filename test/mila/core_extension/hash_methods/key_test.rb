require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class KeyTest < ::Minitest::Test
        parallelize_me!

        include Support::Rescue

        def test_underscore_keeps_a_symbol_a_symbol
          underscored_key = Key.underscore(:firstName)

          assert_equal :first_name, underscored_key
        end

        def test_underscore_keeps_a_string_a_string
          underscored_key = Key.underscore("lastName")

          assert_equal "last_name", underscored_key
        end

        def test_underscore_leaves_other_keys_alone
          underscored_key = Key.underscore(3)

          assert_equal 3, underscored_key
        end

        def test_underscore_leaves_array_keys_alone
          underscored_key = Key.underscore([])

          assert_equal [], underscored_key
        end

        def test_camelize_defaults_to_upper
          camelized_key = Key.camelize(:first_name)

          assert_equal :FirstName, camelized_key
        end

        def test_camelize_keeps_a_string_a_string
          camelized_key = Key.camelize("last_name")

          assert_equal "LastName", camelized_key
        end

        def test_camelize_with_lower_keeps_a_symbol_a_symbol
          camelized_key = Key.camelize(:first_name, first_letter: :lower)

          assert_equal :firstName, camelized_key
        end

        def test_camelize_with_lower_keeps_a_string_a_string
          camelized_key = Key.camelize("last_name", first_letter: :lower)

          assert_equal "lastName", camelized_key
        end

        def test_camelize_leaves_other_keys_alone
          camelized_key = Key.camelize(3)

          assert_equal 3, camelized_key
        end

        def test_symbolize_a_string
          symbolized_key = Key.symbolize("first_name")

          assert_equal :first_name, symbolized_key
        end

        def test_symbolize_a_symbol
          symbolized_key = Key.symbolize(:first_name)

          assert_equal :first_name, symbolized_key
        end

        def test_symbolize_leaves_an_integer_alone
          symbolized_key = Key.symbolize(3)

          assert_equal 3, symbolized_key
        end

        def test_symbolize_leaves_an_array_alone
          symbolized_key = Key.symbolize([])

          assert_equal [], symbolized_key
        end

        def test_camelize_rejects_a_bad_first_letter_for_any_key
          assert_kind_of(ArgumentError, error_from { Key.camelize(1, first_letter: :bad) })
        end

        def test_verify_first_letter_refuses_anything_but_upper_or_lower
          assert_raises(ArgumentError) { Key.verify_first_letter(:middle) }
        end
      end
    end
  end
end
