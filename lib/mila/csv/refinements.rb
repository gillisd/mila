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
      EXTENSIONS.each do |target, extensions|
        refine(target) { import_methods(*extensions) }
      end
    end
  end
end
