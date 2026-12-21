module Mila
  module CSV
    # Conversion carries errors raised by the caller's converters out of a read as they are, apart from the errors
    # `CSV` itself raises while reading.
    module Conversion # :nodoc:
      OPTIONS = [:converters, :header_converters].freeze

      # Failure carries the error a converter raised as its cause.
      class Failure < StandardError
      end

      private_constant :OPTIONS

      class << self
        # Returns the reading options with each Proc converter wrapped, so what it raises arrives as a Failure.
        def guard_options(options)
          guarded = options.slice(*OPTIONS).transform_values { guard_converters(it) }
          options.merge(guarded)
        end

        private

        def guard_converters(converters)
          return converters.map { guard_converter(it) } if converters.is_a?(::Array)

          guard_converter(converters)
        end

        # Keeps the converter's number of parameters, because `CSV` passes a FieldInfo by its arity.
        def guard_converter(converter)
          return converter unless converter.is_a?(Proc)
          return ->(field) { guard { converter.call(field) } } if converter.arity == 1

          ->(field, info) { guard { converter.call(field, info) } }
        end

        def guard
          begin
            yield
          rescue StandardError
            raise Failure
          end
        end
      end
    end
    private_constant :Conversion
  end
end
