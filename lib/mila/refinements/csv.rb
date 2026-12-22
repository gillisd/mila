require "stringio"

module Mila
  module Refinements
    # Adds CSV writing to collections, hashes, structs and data objects, and CSV reading to strings, IOs and paths,
    # in the file that uses it.
    #
    # ```
    # using Mila::Refinements::CSV
    #
    # [{ id: 1, total: 20 }].to_csv           # => "id,total\n1,20\n"
    # { id: 1, total: 20 }.to_csv             # => "id,total\n1,20\n"
    # [1, 20].to_csv                          # => "1,20\n"
    # "id,total\n1,20\n".each_csv_record.to_a # => [{id: "1", total: "20"}]
    # ```
    #
    # See Mila::CSV.
    module CSV
      refine(::Enumerable) { import_methods Mila::CSV::OutputMethods, Mila::CSV::CollectionMethods }
      refine(::Array) { import_methods Mila::CSV::OutputMethods, Mila::CSV::CollectionMethods }
      refine(::Hash) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
      refine(::Struct) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
      refine(::Data) { import_methods Mila::CSV::OutputMethods, Mila::CSV::RecordMethods }
      refine(::String) { import_methods Mila::CSV::InputMethods }
      refine(::IO) { import_methods Mila::CSV::InputMethods }
      refine(::StringIO) { import_methods Mila::CSV::InputMethods }
      refine(::Pathname) { import_methods Mila::CSV::InputMethods }
    end
  end
end
