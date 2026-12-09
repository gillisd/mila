require "csv"

module Mila
  module CSV
    # Document writes a collection as CSV to a string, an IO or a `CSV::Table`.
    #
    # ```
    # document = Mila::CSV::Document.for([{ id: 1, total: 20 }, { id: 2, total: 35 }])
    #
    # document.to_s     # => "id,total\n1,20\n2,35\n"
    # document.to_table # => #<CSV::Table mode:col_or_row row_count:3>
    # document.write($stdout)
    # ```
    #
    class Document < Data.define(:source, :headers, :options)
      # Returns a document for `enum`. Columns follow the field order of the first item.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # Mila::CSV::Document.for(orders).to_s                             # => "id,total\n1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: false).to_s             # => "1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: [:order, :amount]).to_s # => "order,amount\n1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, col_sep: ";").to_s               # => "id;total\n1;20\n2;35\n"
      # Mila::CSV::Document.for([{ id: 1 }], force_quotes: true).to_s    # => "\"id\"\n\"1\"\n"
      # Mila::CSV::Document.for([]).to_s                                 # => ""
      # Mila::CSV::Document.for(orders, headers: nil)                    # => raises ArgumentError
      # Mila::CSV::Document.for(orders, headers: [1, 2])                 # => raises ArgumentError
      # ```
      def self.for(enum, headers: true, **options)
        new(source: enum, headers:, options:)
      end

      def initialize(source:, headers:, options:) # :nodoc:
        raise ArgumentError, "source must be Enumerable, not #{source.inspect}" unless source.respond_to?(:each)

        verify_col_sep(options.fetch(:col_sep, ","))
        verify_headers(headers)
        super
      end

      # Returns the column separator.
      #
      # ```
      # Mila::CSV::Document.for([]).col_sep               # => ","
      # Mila::CSV::Document.for([], col_sep: ";").col_sep # => ";"
      # ```
      def col_sep
        options.fetch(:col_sep, ",")
      end

      # Returns a document that takes its headers from the first item.
      #
      # ```
      # document = Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: false)
      #
      # document.to_s              # => "1,20\n"
      # document.with_headers.to_s # => "id,total\n1,20\n"
      #
      # Mila::CSV::Document.for([[:id, :total], [1, 20]], headers: false).with_headers.to_s # => "id,total\n1,20\n"
      # ```
      def with_headers
        with(headers: true)
      end

      # Returns the given headers, or else the field names of the first item. Reading that item from the
      # source means a source that can only be read once no longer holds it for the next write.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).header_values                     # => [:id, :total]
      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).header_values                   # => [:id, :total]
      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:a, :b]).header_values # => [:a, :b]
      # Mila::CSV::Document.for([]).header_values                                         # => []
      #
      # lines = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }
      # document = Mila::CSV::Document.for(lines)
      # document.header_values # => [:v]
      # document.to_s          # => "v\ny\n"
      # ```
      def header_values
        return given_header_values if headers in Array

        source.first(1).flat_map { find_names(Record.new(it)) }
      end

      # Returns a document that separates columns with `char`.
      #
      # ```
      # document = Mila::CSV::Document.for([{ id: 1, total: 20 }])
      #
      # document.with_col_sep("|").to_s  # => "id|total\n1|20\n"
      # document.with_col_sep("\t").to_s # => "id\ttotal\n1\t20\n"
      # ```
      def with_col_sep(char)
        with(options: options.merge(col_sep: char))
      end

      # Writes the CSV to `io` and returns the `CSV` that wrote it.
      #
      # ```
      # io = StringIO.new
      #
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).write(io)
      # io.string # => "id,total\n1,20\n"
      # ```
      def write(io)
        ::CSV.new(io, **options).tap { |csv| each_row { csv << it } }
      end

      # Returns the CSV as a string.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).to_s # => "id,total\n1,20\n"
      #
      # Mila::CSV::Document.for([{ id: 1, total: 20 }, { total: 35, id: 2 }, { total: 50 }]).to_s
      # # => "id,total\n1,20\n2,35\n,50\n"
      #
      # Mila::CSV::Document.for([[1, 20]]).to_s
      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
      #
      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:id]).to_s
      # # => raises Mila::CSV::Error, "headers [:id] name 1 column but the first item has 2"
      # ```
      def to_s
        ::CSV.generate(**options) { |csv| each_row { csv << it } }
      end

      # Returns the collection as a `CSV::Table`, whose headers are the given headers or the field names of
      # the first item, even with `headers: false`.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      # table = Mila::CSV::Document.for(orders).to_table
      #
      # table[:total] # => [20, 35]
      # table.to_a    # => [[:id, :total], [1, 20], [2, 35]]
      #
      # Mila::CSV::Document.for(orders, headers: false).to_table.to_a # => [[:id, :total], [1, 20], [2, 35]]
      # Mila::CSV::Document.for([[1, 20]], headers: false).to_table
      # # => raises Mila::CSV::Error, "first item [1, 20] has no names to use as table headers; ..."
      # ```
      def to_table
        header_row, *rows = each_row(named: true).to_a
        ::CSV::Table.new(rows.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
      end

      private

      def verify_col_sep(separator)
        return if separator.is_a?(String) && !separator.empty?

        raise ArgumentError, "col_sep must be a non-empty String, not #{separator.inspect}"
      end

      def verify_headers(headers)
        unless headers in true | false | Array
          raise ArgumentError, "headers must be true, false or an Array, not #{headers.inspect}"
        end
        return unless headers.is_a?(Array) && !headers.all? { it in String | Symbol }

        raise ArgumentError, "headers must name columns with Strings or Symbols, not #{headers.inspect}"
      end

      def each_row(named: headers != false, &)
        return enum_for(__method__, named:) unless block_given?

        columns = yield_records(named:, &)
        yield given_header_values if columns.nil? && named && headers.is_a?(Array)
      end

      def yield_records(named:)
        columns = nil
        source.each do
          record = Record.new(it)
          if columns
            yield select_values(record, columns:)
          else
            columns = yield_first_item(record, named:) { yield it }
          end
        end
        columns
      end

      def yield_first_item(record, named:)
        columns = find_columns(record)
        yield build_header_row(record) if named
        yield record.values_at(*columns) unless taken_as_headers?(record)
        columns
      end

      def find_columns(record)
        reject_empty(record)
        return read_header_row(record) if taken_as_headers?(record)
        return [] if record.positional?

        record.header_values
      end

      def find_names(record)
        reject_empty(record)
        return record.header_values if holds_text_names?(record)

        raise Error, "first item #{record.item.inspect} has values that are not text, so it has no header values"
      end

      def read_header_row(record)
        return record.header_values if holds_text_names?(record)

        raise Error, "first item #{record.item.inspect} was taken as headers; pass headers: false to write it as data"
      end

      def select_values(record, columns:)
        return select_positional_values(record, columns:) if record.positional?

        counts = record.header_values.tally
        extra = counts.flat_map { |name, count| [name] * (count - columns.count(name)).clamp(0, count) }
        return record.values_at(*columns) if extra.empty?

        raise Error, "item #{record.item.inspect} has fields #{extra.inspect} that the first item has no column for"
      end

      def select_positional_values(record, columns:)
        values = record.values
        return values if columns.empty?
        return values + Array.new(columns.size - values.size) if values.size <= columns.size

        noun = columns.size == 1 ? "column" : "columns"
        raise Error, "item #{record.item.inspect} has #{values.size} values " \
                     "but the first item has #{columns.size} #{noun}"
      end

      def reject_empty(record)
        raise Error, "first item #{record.item.inspect} has no fields to use as columns" if record.values.empty?
      end

      def holds_text_names?(record)
        !record.positional? || record.item.all? { it in String | Symbol }
      end

      def build_header_row(record)
        if headers == false && record.positional?
          raise Error, "first item #{record.item.inspect} has no names to use as table headers; " \
                       "pass headers: true or an Array"
        end
        return find_names(record) unless headers in Array

        reject_misfit_headers(record)
        given_header_values
      end

      def reject_misfit_headers(record)
        return if headers.size == record.values.size

        columns = headers.size == 1 ? "column" : "columns"
        raise Error, "headers #{headers.inspect} name #{headers.size} #{columns} " \
                     "but the first item has #{record.values.size}"
      end

      def given_header_values
        headers.map(&:to_sym)
      end

      def taken_as_headers?(record)
        headers == true && record.positional?
      end
    end
  end
end
