require "csv"

#==== Options for Generating
#
# Options for generating, described in detail below, include:
# * row_sep: Specifies the row separator; used to delimit rows.
#  * col_sep: Specifies the column separator; used to delimit fields.
#  * quote_char: Specifies the quote character; used to quote fields.
#  * write_headers: Specifies whether headers are to be written.
#  * force_quotes: Specifies whether each output field is to be quoted.
#  * quote_empty: Specifies whether each empty output field is to be
# quoted.
#  * write_converters: Specifies the field converters to be used in
#  writing.
#    * write_nil_value: Specifies the object that is to be substituted for
# each nil-valued field.
#  * write_empty_value: Specifies the object that is to be substituted for
# each empty field.
#
#  ====== Option row_sep
#
# Specifies the row separator, a String or the Symbol :auto (see below),
#  to be used for both parsing and generating.
#
#    Default value:
#    CSV::DEFAULT_OPTIONS.fetch(:row_sep) # => :auto
#
module Mila
  module CSV
    class Sink < Data.define(:enum, :headers, :header_values, :col_sep)
      # noinspection RubyUnusedLocalVariable
      def self.for(enum, headers: true, col_sep: ",")
        header_values = nil
        case headers
        in true
          headers = true
          header_values = []
        in Array => header_values
          headers = true
        end

        instance = new(
          enum: enum.to_enum,
          headers:,
          header_values:,
          col_sep:,
        )
        instance.with_headers if headers
      end

      def with_headers
        with(headers: true)
          .with_header_values
      end

      def write(io)
        CSV.new(io, **csv_options).tap do |csv|
          enum.lazy.each do
            csv << it
          end
        end
      end

      def to_table
        csv_options => { headers: }
        enum
          .map { values_for(it) }
          .map { CSV::Row.new(headers, it) }
          .then { CSV::Table.new it, headers: }
      end

      def to_s
        CSV.generate(**csv_options) do |csv|
          enum.each do
            csv << it
          end
        end
      end

      def with_delim(char)
        with(col_sep: char)
      end

      protected

      def with_header_values
        case self
        in { enum: Enumerator => enum }
          ## pass
        in { enum: Enumerable => enum }
          return enum
                 .to_enum
                 .then { with(enum: it) }
                 .with_header_values
        else
          raise ArgumentError, "enum type not supported: #{enum.class}"
        end

        first = enum.next
        header_values = extract_header_values first

        raise ArgumentError, "Header extraction successful but no headers found" if header_values.empty?

        with(header_values:)
      end

      private

      def extract_header_values(record)
        result = begin
          case record
          when Hash then record.keys
          when Array then record
          else
            if record.respond_to?(:headers)
              record.headers
            elsif record.respond_to?(:members)
              record.members
            elsif record.respond_to?(:keys)
              record.keys
            else
              raise ArgumentError, "Not supported #{record}"
            end
          end
        end
        result.map(&:to_sym)
      end

      def values_for(item)
        case item
        when Hash then item.values
        when Array then item
        else
          if item.respond_to?(:values)
            item.values
          elsif item.respond_to?(:deconstruct)
            item.deconstruct
          elsif item.respond_to?(:deconstruct_keys)
            item.deconstruct_keys(nil).values
          else
            raise ArgumentError, "Not supported #{item}"
          end
        end
      end

      # noinspection RubyUnusedLocalVariable
      def csv_options
        write_headers = false
        headers = false

        header_options = (
          case self
          in { headers: true => write_headers, header_values: [Symbol, *] => headers }
            { headers:, write_headers: }
          in { headers: true => write_headers, header_values: [] => headers }
            with_header_values.send(__method__.to_sym)
          end
        )

        {
          col_sep:,
          **header_options,
        }
      end
    end
  end
end
