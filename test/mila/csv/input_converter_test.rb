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

      def test_converter_that_calls_the_csv_malformed_raises_a_csv_error
        converter = ->(_field) { raise ::CSV::MalformedCSVError.new("mine", 1) }

        assert_kind_of(Error, error_from { "a\n1\n".each_csv_record(converters: converter).to_a })
      end

      def test_converter_error_has_no_added_cause
        converter = ->(_field) { raise KeyError, "mine" }

        assert_nil error_from { "a\n1\n".each_csv_record(converters: converter).to_a }.cause
      end

      def test_converter_of_two_parameters_receives_the_field_info
        converter = ->(field, info) { "#{info.header}#{field}" }
        records = "a\n1\n".each_csv_record(converters: converter)

        assert_equal [{ a: "a1" }], records.to_a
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

      def test_frozen_converter_error_passes_through
        error = KeyError.new("mine").freeze
        converter = ->(_field) { raise error }

        assert_same(error, error_from { "a\n1\n".each_csv_record(converters: converter).to_a })
      end

      def test_converters_run_in_the_fiber_of_the_caller
        fiber = Fiber.current
        converter = ->(_field) { Fiber.current.equal?(fiber) }
        records = "a\n1\n".each_csv_record(converters: converter)

        assert_equal [{ a: true }], records.to_a
      end

      def test_skip_lines_stop_iteration_passes_through
        matcher = Object.new.tap { it.define_singleton_method(:match) { |_line| raise StopIteration } }

        assert_raises(StopIteration) { "a\n1\n".each_csv_record(skip_lines: matcher).to_a }
      end

      def test_block_malformed_csv_error_is_kept_as_the_cause
        error = ::CSV::MalformedCSVError.new("mine", 7)

        failing = ->(_record) { raise error }

        assert_same(error, error_from { "a\n1\n".each_csv_record(&failing) }.cause)
      end
    end
  end
end
