module Mila
  # CSV writes collections of hashes, arrays, structs, data objects or CSV rows as CSV.
  #
  # ```
  # require "mila/core_ext/csv"
  #
  # [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
  # ```
  #
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, arrays included,
    # everywhere, without `using`. Calling it again changes nothing. `require "mila/core_ext/csv"` calls it.
    #
    # ```
    # Mila::CSV.extend_core!
    #
    # [{ id: 1, total: 20 }].to_csv              # => "id,total\n1,20\n"
    # [1, 20].to_csv                             # => "1,20\n"
    # [{ id: 1, total: 20 }].to_csv_table.to_csv # => "id,total\n1,20\n"
    # ```
    def self.extend_core!
      return if ::Enumerable <= EnumerableMethods

      ::Enumerable.prepend EnumerableMethods
      ::Array.prepend EnumerableMethods
      ::Hash.prepend HashMethods
      [::IO, ::StringIO].each { it.prepend IOMethods, TSVMethods }
      ::String.prepend StringMethods, TSVMethods
      ::Pathname.prepend PathnameMethods, TSVMethods
    end
  end
end
