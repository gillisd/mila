require "stringio"

module Mila
  module CSV
    # Adds the methods of EnumerableMethods to every enumerable, arrays included, in the file
    # that uses it. To add them everywhere instead, `require "mila/core_extension/csv"`.
    #
    # ```
    # using Mila::CSV::Refinements
    #
    # [{ id: 1, total: 20 }].to_csv   # => "id,total\n1,20\n"
    # Set[{ id: 1 }].to_csv           # => "id\n1\n"
    # [[:id, :total], [1, 20]].to_csv # => "id,total\n1,20\n"
    # [1, 20].to_csv                  # => "1,20\n"
    # { id: 1, total: 20 }.to_csv     # => "id,total\n1,20\n"
    # ```
    #
    module Refinements
      refine ::Enumerable do
        import_methods EnumerableMethods
      end

      refine ::Array do
        import_methods EnumerableMethods
      end

      refine ::Hash do
        import_methods EnumerableMethods, RecordMethods
      end

      refine ::Struct do
        import_methods EnumerableMethods, RecordMethods
      end

      refine ::Data do
        import_methods EnumerableMethods, RecordMethods
      end

      refine ::IO do
        import_methods IOMethods, TSVMethods
      end

      refine ::StringIO do
        import_methods IOMethods, TSVMethods
      end

      refine ::String do
        import_methods StringMethods, TSVMethods
      end

      refine ::Pathname do
        import_methods PathnameMethods, TSVMethods
      end
    end
  end
end
