# Requiring this file adds CSV writing to every collection, hash, struct and data object, and CSV reading to every
# string, IO and path, everywhere, as `using Mila::Refinements::CSV` does in one file. It replaces the csv gem's
# `Array#to_csv`, so an array of rows is written as rows. `CSV::Row` and `CSV::Table` keep writing as the csv gem does.
#
# ```
# require "mila/core_extension/csv"
#
# [{ id: 1, total: 20 }].to_csv   # => "id,total\n1,20\n"
# [[:id, :total], [1, 20]].to_csv # => "id,total\n1,20\n"
# "id\n1\n".each_csv_record.to_a  # => [{id: "1"}]
# ```
#
# In a Gemfile: `gem "mila", require: "mila/core_extension/csv"`. On the command line:
# `ruby -rmila/core_extension/csv -e '...'`.

require "csv"
require "stringio"
require_relative "../../mila"

[Enumerable, Array].each { it.prepend Mila::CSV::CollectionMethods, Mila::CSV::OutputMethods }
[Hash, Struct, Data].each { it.prepend Mila::CSV::RecordMethods, Mila::CSV::OutputMethods }
[String, IO, StringIO, Pathname].each { it.prepend Mila::CSV::InputMethods }
CSV::Row.prepend Mila::CSV::RowMethods
