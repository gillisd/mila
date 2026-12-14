# Requiring this file adds Mila::CSV's methods to every collection, everywhere, as Mila::CSV.extend_core! does,
# and as `using Mila::CSV::Refinements` does in one file.
#
# ```
# require "mila/core_extension/csv"
#
# [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
# ```
#
# In a Gemfile: `gem "mila", require: "mila/core_extension/csv"`. On the command line:
# `ruby -rmila/core_extension/csv -e '...'`.

require_relative "../../mila"

Mila::CSV.extend_core!
