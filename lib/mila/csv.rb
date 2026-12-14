require "stringio"

module Mila
  # CSV writes any hash, struct, data object or collection as CSV, and streams CSV records in from any IO,
  # string or file, a line at a time.
  #
  # ```
  # require "mila/core_extension/csv"
  #
  # [{ id: 1, total: 20 }].to_csv                                # => "id,total\n1,20\n"
  # { id: 1, total: 20 }.to_csv                                  # => "id,total\n1,20\n"
  # $stdin.each_csv_record.select { it[:total].to_i > 10 }.write_csv($stdout)
  # ```
  #
  module CSV
    # The core classes CSV extends, each with the modules that extend it, later ones taking precedence.
    EXTENSIONS = {
      ::Enumerable => [EnumerableMethods],
      ::Array => [EnumerableMethods],
      ::Hash => [EnumerableMethods, RecordMethods],
      ::Struct => [EnumerableMethods, RecordMethods],
      ::Data => [EnumerableMethods, RecordMethods],
      ::IO => [IOMethods, TSVMethods],
      ::StringIO => [IOMethods, TSVMethods],
      ::String => [StringMethods, TSVMethods],
      ::Pathname => [PathnameMethods, TSVMethods],
    }.freeze
    private_constant :EXTENSIONS

    # Adds the CSV methods everywhere, without `using`: writing to every enumerable, hash, struct and data object,
    # and reading to every IO, StringIO, String and Pathname. Calling it again changes nothing.
    # `require "mila/core_extension/csv"` calls it. It replaces the csv gem's own `Array#to_csv` in the whole process,
    # so an array of rows is written as rows, not as one line.
    #
    # ```
    # Mila::CSV.extend_core!
    #
    # [{ id: 1, total: 20 }].to_csv              # => "id,total\n1,20\n"
    # { id: 1, total: 20 }.to_csv                # => "id,total\n1,20\n"
    # [1, 20].to_csv                             # => "1,20\n"
    # [[:id, :total], [1, 20]].to_csv            # => "id,total\n1,20\n", where the csv gem gives
    #                                            #    "\"[:id, :total]\",\"[1, 20]\"\n"
    # [[1, 2]].to_csv
    # # => raises Mila::CSV::Error, "first item [1, 2] was taken as headers; pass headers: false to write it as data"
    # [{ id: 1, total: 20 }].to_csv_table.to_csv # => "id,total\n1,20\n"
    # "id\n1\n".each_csv_record.to_a              # => [{id: "1"}]
    # ```
    def self.extend_core!
      return if ::Enumerable <= EnumerableMethods

      EXTENSIONS.each do |target, extensions|
        extensions.each { target.prepend(it) }
      end
    end
  end
end
