require_relative "../../test_helper"

module Mila
  module CSV
    class InputConverterTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Mila::Refinements::CSV

      def test_converter_stop_iteration_passes_through
        converter = -> { it == "2" ? raise(StopIteration) : it }

        assert_raises(StopIteration) { "a\n1\n2\n3\n".each_csv_record(converters: [converter]).to_a }
      end

      def test_converter_malformed_csv_error_passes_through
        error = ::CSV::MalformedCSVError.new("mine", 7)
        converter = ->(_field) { raise error }

        assert_same(error, error_from { "a\n1\n".each_csv_record(converters: converter).to_a })
      end

      def test_converter_error_has_no_added_cause
        converter = ->(_field) { raise KeyError, "mine" }

        assert_nil error_from { "a\n1\n".each_csv_record(converters: converter).to_a }.cause
      end

      def test_converter_of_two_parameters_receives_the_field_info
        converter = ->(field, info) { "#{info.header}#{field}" }

        assert_equal [{ a: "a1" }], "a\n1\n".each_csv_record(converters: converter).to_a
      end

      def test_header_converter_error_passes_through
        converter = ->(_name) { raise KeyError, "mine" }

        assert_raises(KeyError) { "a\n1\n".each_csv_record(header_converters: converter).to_a }
      end

      def test_header_converter_stop_iteration_passes_through
        converter = ->(_name) { raise StopIteration }

        assert_raises(StopIteration) { "a\n1\n".each_csv_record(header_converters: converter).to_a }
      end

      def test_converter_interrupt_passes_through
        converter = ->(_field) { raise Interrupt }

        assert_raises(Interrupt) { "a\n1\n".each_csv_record(converters: converter).to_a }
      end
    end
  end
end
