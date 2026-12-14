require "csv"

module Mila
  module CSV
    # Document writes a collection as CSV to a string, an IO or a `CSV::Table`.
    #
    # ```
    # document = Mila::CSV::Document.for([{ id: 1, total: 20 }, { id: 2, total: 35 }])
    #
    # document.to_s             # => "id,total\n1,20\n2,35\n"
    # document.to_table.headers # => [:id, :total]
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
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).column_names                     # => [:id, :total]
      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).column_names                   # => [:id, :total]
      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:a, :b]).column_names # => [:a, :b]
      # Mila::CSV::Document.for([]).column_names                                         # => []
      #
      # lines = StringIO.new("x\ny\n").each_line.lazy.map { { v: it.chomp } }
      # document = Mila::CSV::Document.for(lines)
      # document.column_names # => [:v]
      # document.to_s          # => "v\ny\n"
      # ```
      def column_names
        return headers.map(&:to_sym) if headers in Array

        source.first(1).flat_map { Layout.for(Record.new(it), headers: false).names }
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
        rows = []
        each_row(named: true) { rows << it }&.verify_table
        header_row, *rows = rows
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

        layout = nil
        line = []
        source.each do
          record = Record.new(it)
          next add_row(layout, record, line:, &) if layout

          layout = Layout.for(record, headers:)
          start(layout, named:, line:, &)
        end
        finish(layout, named:, line:, &)
      end

      def add_row(layout, record, line:)
        layout.values? ? line << layout.value_for(record) : yield(layout.row_for(record))
      end

      def start(layout, named:, line:)
        return line.concat(layout.first_row) if layout.values?

        yield layout.header_row if named
        yield layout.first_row unless layout.header_item?
      end

      def finish(layout, named:, line:)
        yield line if layout&.values?
        yield headers.map(&:to_sym) if layout.nil? && named && headers.is_a?(Array)
        layout
      end
    end
  end
end
