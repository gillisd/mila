require_relative "../../test_helper"

module Mila
  module CoreExtension
    class InflectionTest < ::Minitest::Test
      include Support::Rescue

      CAMEL_TO_UNDERSCORE = {
        "Product" => "product",
        "SpecialGuest" => "special_guest",
        "ApplicationController" => "application_controller",
        "Area51Controller" => "area51_controller",
        "AppCDir" => "app_c_dir",
        "Accountsv2N2Test" => "accountsv2_n2_test",
      }.freeze

      UNDERSCORE_TO_LOWER_CAMEL = {
        "product" => "product",
        "special_guest" => "specialGuest",
        "application_controller" => "applicationController",
        "area51_controller" => "area51Controller",
      }.freeze

      CAMEL_TO_UNDERSCORE_WITHOUT_REVERSE = {
        "HTMLTidy" => "html_tidy",
        "HTMLTidyGenerator" => "html_tidy_generator",
        "FreeBSD" => "free_bsd",
        "HTML" => "html",
        "ForceXMLController" => "force_xml_controller",
        product: "product",
      }.freeze

      CAMEL_WITH_MODULE_TO_UNDERSCORE_WITH_SLASH = {
        "Admin::Product" => "admin/product",
        "Users::Commission::Department" => "users/commission/department",
        "UsersSection::CommissionDepartment" => "users_section/commission_department",
      }.freeze

      def test_camelize
        assert_equal(CAMEL_TO_UNDERSCORE.keys, CAMEL_TO_UNDERSCORE.values.map { Inflection.camelize(it) })
      end

      def test_camelize_defaults_to_upper
        assert_equal "Capital", Inflection.camelize("capital")
      end

      def test_camelize_upcases_the_first_letter
        assert_equal "Capital", Inflection.camelize("capital", first_letter: :upper)
      end

      def test_camelize_with_lower_downcases_the_first_letter
        assert_equal "capital", Inflection.camelize("Capital", first_letter: :lower)
      end

      def test_camelize_with_underscores
        assert_equal "CamelCase", Inflection.camelize("Camel_Case")
      end

      def test_camelize_with_invalid_first_letter_raises
        assert_kind_of(ArgumentError, error_from { Inflection.camelize("Camel_Case", first_letter: :middle) })
      end

      def test_camelize_with_invalid_first_letter_names_the_options
        error = error_from { Inflection.camelize("Camel_Case", first_letter: :middle) }

        assert_equal "first_letter must be :upper or :lower, not :middle", error.message
      end

      def test_camelize_with_nil_first_letter_raises
        assert_kind_of(ArgumentError, error_from { Inflection.camelize("Camel_Case", first_letter: nil) })
      end

      def test_camelize_with_module
        expected = CAMEL_WITH_MODULE_TO_UNDERSCORE_WITH_SLASH.keys

        assert_equal(expected, CAMEL_WITH_MODULE_TO_UNDERSCORE_WITH_SLASH.values.map { Inflection.camelize(it) })
      end

      def test_underscore
        assert_equal(CAMEL_TO_UNDERSCORE.values, CAMEL_TO_UNDERSCORE.keys.map { Inflection.underscore(it) })
      end

      def test_underscore_without_reverse
        expected = CAMEL_TO_UNDERSCORE_WITHOUT_REVERSE.values

        assert_equal(expected, CAMEL_TO_UNDERSCORE_WITHOUT_REVERSE.keys.map { Inflection.underscore(it) })
      end

      def test_underscore_with_slashes
        expected = CAMEL_WITH_MODULE_TO_UNDERSCORE_WITH_SLASH.values

        assert_equal(expected, CAMEL_WITH_MODULE_TO_UNDERSCORE_WITH_SLASH.keys.map { Inflection.underscore(it) })
      end

      def test_underscore_to_lower_camel
        expected = UNDERSCORE_TO_LOWER_CAMEL.values

        assert_equal(expected, UNDERSCORE_TO_LOWER_CAMEL.keys.map { Inflection.camelize(it, first_letter: :lower) })
      end

      def test_underscore_converts_dashes
        assert_equal "first_name", Inflection.underscore("first-name")
      end
    end
  end
end
