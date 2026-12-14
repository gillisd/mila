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

      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend EnumerableMethods
      [::Hash, ::Struct].each { it.prepend RecordMethods }
      ::Data.prepend RecordMethods, EnumerableMethods
      [::IO, ::StringIO].each { it.prepend IOMethods, TSVMethods }
      ::String.prepend StringMethods, TSVMethods
      ::Pathname.prepend PathnameMethods, TSVMethods
    end
  end
end
