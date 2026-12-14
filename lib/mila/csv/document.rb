require "csv"
require "stringio"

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
      # Returns a document for `source`, taking any writing option of `CSV.new`. Columns follow the field order of
      # the first item; given headers rename them, or pick them when they are the first item's own names.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # Mila::CSV::Document.for(orders).to_s                             # => "id,total\n1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: false).to_s             # => "1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: [:order, :amount]).to_s # => "order,amount\n1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: [:total, :id]).to_s     # => "total,id\n20,1\n35,2\n"
      # Mila::CSV::Document.for(orders, write_headers: false).to_s       # => "1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, col_sep: ";").to_s               # => "id;total\n1;20\n2;35\n"
      # Mila::CSV::Document.for([]).to_s                                 # => ""
      # Mila::CSV::Document.for(orders, headers: nil)                    # => raises ArgumentError
      # ```
      def self.for(source, headers: true, **options)
        new(source:, headers:, options:)
      end

      def initialize(source:, headers:, options:) # :nodoc:
        verify_headers(headers)
        super
      end

      # Returns the given headers, or else the field names of the first item. Reading them can use up a source that
      # can only be read once.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).column_names                    # => [:id, :total]
      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).column_names                  # => [:id, :total]
      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:a, :b]).column_names # => [:a, :b]
      # Mila::CSV::Document.for([1, 2]).column_names                                    # => []
      # Mila::CSV::Document.for([[1, 20]], headers: false).column_names                 # => []
      # Mila::CSV::Document.for([]).column_names                                        # => []
      # ```
      def column_names
        layouts = source.first(1).map { Layout.new(Record.new(it), headers:) }
        headers.is_a?(Array) ? headers.map(&:to_sym) : layouts.flat_map(&:column_names)
      end

      # Writes the CSV to `io` and returns `io`.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).write(StringIO.new).string # => "id,total\n1,20\n"
      # ```
      def write(io)
        unless io.respond_to?(:write) && !io.is_a?(::Pathname)
          raise ArgumentError, "write takes an IO; open a file to write to it, not #{io.inspect}"
        end

        csv = ::CSV.new(io, **options)
        rows.each { csv << prepare_row(it) }
        io
      end

      # Returns the CSV as a string.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }, { total: 35, id: 2 }, { total: 50 }]).to_s
      # # => "id,total\n1,20\n2,35\n,50\n"
      #
      # Mila::CSV::Document.for([[1, 20]]).to_s
      # # => raises Mila::CSV::Error, "first item [1, 20] was taken as headers; pass headers: false to write it as data"
      # ```
      def to_s
        write(StringIO.new).string
      end

      # Returns the collection as a `CSV::Table`, whose headers are the given headers or the field names of the
      # first item, even with `headers: false`.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # Mila::CSV::Document.for(orders).to_table[:total]              # => [20, 35]
      # Mila::CSV::Document.for(orders, headers: false).to_table.to_a # => [[:id, :total], [1, 20], [2, 35]]
      # Mila::CSV::Document.for([1, 2]).to_table
      # # => raises Mila::CSV::Error, "the first item, 1, is a value, so there are no columns to make a table from"
      # ```
      def to_table
        sequence = rows(named: true)
        header_row, *body = sequence.to_a
        sequence.layout&.verify_table
        ::CSV::Table.new(body.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
      end

      private

      def verify_headers(headers)
        return if headers in true | false
        return if headers.is_a?(Array) && headers.any? && headers.all? { it in String | Symbol }

        raise ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not #{headers.inspect}"
      end

      def prepare_row(row)
        texts = row.select { it in ::String | ::Symbol }
        if (cell = texts.find { !it.encoding.ascii_compatible? })
          raise Error, "cell #{cell.inspect} is in #{cell.encoding}, which CSV cannot write"
        end
        return row if texts.all? { it.to_s.ascii_only? }

        row.map { it.nil? ? it : it.to_s.b }
      end

      def rows(named: headers != false && options.fetch(:write_headers, true))
        RowSequence.new(source, headers:, named:)
      end
    end
  end
end
