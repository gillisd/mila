require "csv"
require "stringio"

module Mila
  module CSV
    # Document writes a collection as CSV to a string, an IO or a `CSV::Table`. A field that an item lacks is blank,
    # and a field with no column raises rather than be left out.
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
      # Returns a document for `source`, a collection or one record, taking any writing option of `CSV.new`. The
      # first item decides the columns: the field names of a record, or none for a row, which is written as it is.
      # Given headers pick the columns of records and are written above rows.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { total: 35, id: 2 }]
      #
      # Mila::CSV::Document.for(orders).to_s                       # => "id,total\n1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: false).to_s       # => "1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, headers: [:total]).to_s    # => "total\n20\n35\n"
      # Mila::CSV::Document.for(orders, write_headers: false).to_s # => "1,20\n2,35\n"
      # Mila::CSV::Document.for(orders, col_sep: ";").to_s         # => "id;total\n1;20\n2;35\n"
      # Mila::CSV::Document.for({ id: 1, total: 20 }).to_s         # => "id,total\n1,20\n"
      # Mila::CSV::Document.for([]).to_s                           # => ""
      #
      # Mila::CSV::Document.for([[1, 20], [2, 35]], headers: [:id, :total]).to_s # => "id,total\n1,20\n2,35\n"
      #
      # Mila::CSV::Document.for(orders, headers: nil)
      # # => raises ArgumentError, "headers must be true, false or an Array of names, not nil"
      # ```
      def self.for(source, headers: true, **options)
        source = [source] if Item.record?(source)
        new(source:, headers:, options:)
      end

      def initialize(headers:, **) # :nodoc:
        unless headers in true | false | ::Array
          raise ArgumentError, "headers must be true, false or an Array of names, not #{headers.inspect}"
        end

        super
      end

      # Returns the given headers, or else the field names of the first item. Reading them can use up a source that
      # can only be read once.
      #
      # ```
      # Mila::CSV::Document.for([{ id: 1, total: 20 }]).column_names                    # => [:id, :total]
      # Mila::CSV::Document.for([{ id: 1, total: 20 }], headers: [:total]).column_names # => [:total]
      # Mila::CSV::Document.for([[1, 20]], headers: [:id, :total]).column_names         # => [:id, :total]
      # Mila::CSV::Document.for([[1, 20]]).column_names                                 # => []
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
      # Mila::CSV::Document.for([{ id: 1 }, { id: 2, total: 35 }]).to_s
      # # => raises Mila::CSV::Error,
      # #    "item {id: 2, total: 35} has fields [:total] that the first item has no column for"
      # ```
      def to_s
        write(StringIO.new).string
      end

      # Returns the collection as a `CSV::Table`, whose headers are the first row written: the given headers, the
      # field names of the first record, or else the first row itself.
      #
      # ```
      # orders = [{ id: 1, total: 20 }, { id: 2, total: 35 }]
      #
      # Mila::CSV::Document.for(orders).to_table[:total]              # => [20, 35]
      # Mila::CSV::Document.for(orders, headers: false).to_table.to_a # => [[:id, :total], [1, 20], [2, 35]]
      # Mila::CSV::Document.for([[:id, :total], [1, 20]]).to_table[:total] # => [20]
      # ```
      def to_table
        header_row, *body = rows(headed: true).to_a
        ::CSV::Table.new(body.map { ::CSV::Row.new(header_row, it) }, headers: header_row.to_a)
      end

      private

      def rows(headed: headers != false && options.fetch(:write_headers, true))
        names = headers if headers.is_a?(::Array)
        RowSequence.new(source, names:, headed:)
      end
    end
  end
end
