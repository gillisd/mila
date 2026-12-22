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
      # Returns a document for `source`, a collection or one `CSV::Row`, taking any writing option of `CSV.new`.
      # Columns follow the field order of the first item; given headers rename them, or pick them when they are the
      # first item's own names; a first row of other names is data.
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
      #
      # Mila::CSV::Document.for([[:id, :total], [1, 20]], headers: [:a, :b]).to_s # => "a,b\nid,total\n1,20\n"
      #
      # Mila::CSV::Document.for(orders, headers: nil)
      # # => raises ArgumentError, "headers must be true, false or an Array of Strings or Symbols, not nil"
      # ```
      def self.for(source, headers: true, **options)
        case source
        in ::CSV::Row then new(source: [source], headers:, options:)
        in ::CSV::Table then for_table(source, headers:, **options)
        else new(source:, headers:, options:)
        end
      end

      # Returns the document for the rows of `table`, whose headers are written even when it has no rows.
      def self.for_table(table, headers:, **options)
        rows = table.by_row.lazy.reject(&:header_row?)
        headers = table.headers if headers == true && rows.none? && table.headers.any?
        new(source: rows, headers:, options:)
      end
      private_class_method :for_table

      def initialize(headers:, **members) # :nodoc:
        heading_options = members.fetch(:options, {}).slice(:write_headers)
        @heading = Heading.for(headers, **heading_options)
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
        rows.column_names
      end

      # Writes the CSV to `io` and returns `io`.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).write(StringIO.new).string # => "id,total\n1,20\n"
      # Mila::CSV::Document.for([{ id: 1 }]).write(Pathname("x"))
      # # => raises ArgumentError, "write takes an IO; open a file to write to it, not #<Pathname:x>"
      # ```
      def write(io)
        unless io.respond_to?(:write) && io.respond_to?(:<<)
          raise ArgumentError, "write takes an IO; open a file to write to it, not #{io.inspect}"
        end

        csv = ::CSV.new(io, **options)
        rows.each { csv << it }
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
      # first hash, struct or data object, even with `headers: false`.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # Mila::CSV::Document.for(orders).to_table[:total]              # => [20, 35]
      # Mila::CSV::Document.for(orders, headers: false).to_table.to_a # => [[:id, :total], [1, 20], [2, 35]]
      # Mila::CSV::Document.for([1, 2]).to_table
      # # => raises Mila::CSV::Error, "the first item, 1, is a value, so there are no columns to make a table from"
      # Mila::CSV::Document.for([[:id], [1]], headers: false).to_table
      # # => raises Mila::CSV::Error,
      # #    "first item [:id] has no names to use as table headers; pass headers: true or an Array"
      # ```
      def to_table
        header_row, *body = RowSequence.new(source, heading: @heading.for_table).to_a
        ::CSV::Table.new(body.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
      end

      private

      def rows
        RowSequence.new(source, heading: @heading)
      end
    end
  end
end
