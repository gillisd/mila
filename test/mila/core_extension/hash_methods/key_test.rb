require_relative "../../../test_helper"

module Mila
  module CoreExtension
    module HashMethods
      class KeyTest < ::Minitest::Test
        def test_underscore_keeps_a_symbol_a_symbol
          assert_equal :first_name, Key.underscore(:firstName)
        end

        def test_underscore_keeps_a_string_a_string
          assert_equal "last_name", Key.underscore("lastName")
        end

        def test_underscore_leaves_other_keys_alone
          assert_equal 3, Key.underscore(3)
        end

        def test_underscore_leaves_array_keys_alone
          assert_equal [], Key.underscore([])
        end

        def test_camelize_defaults_to_upper
          assert_equal :FirstName, Key.camelize(:first_name)
        end

        def test_camelize_keeps_a_string_a_string
          assert_equal "LastName", Key.camelize("last_name")
        end

        def test_camelize_with_lower_keeps_a_symbol_a_symbol
          assert_equal :firstName, Key.camelize(:first_name, first_letter: :lower)
        end

        def test_camelize_with_lower_keeps_a_string_a_string
          assert_equal "lastName", Key.camelize("last_name", first_letter: :lower)
        end

        def test_camelize_leaves_other_keys_alone
          assert_equal 3, Key.camelize(3)
        end

        def test_symbolize_a_string
          assert_equal :first_name, Key.symbolize("first_name")
        end

        def test_symbolize_a_symbol
          assert_equal :first_name, Key.symbolize(:first_name)
        end

        def test_symbolize_leaves_an_integer_alone
          assert_equal 3, Key.symbolize(3)
        end

        def test_symbolize_leaves_an_array_alone
          assert_equal [], Key.symbolize([])
        end
      end
    end
  end
end
