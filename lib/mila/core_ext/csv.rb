# Requiring this file adds Mila::CSV's methods to every collection, everywhere, as Mila::CSV.extend_core! does.
# The autoloader never loads it, so eager loading mila patches nothing.
#
# ```
# require "mila/core_ext/csv"
#
# [{ id: 1, total: 20 }].to_csv # => "id,total\n1,20\n"
# ```
#
# In a Gemfile: `gem "mila", require: "mila/core_ext/csv"`. On the command line: `ruby -rmila/core_ext/csv -e '...'`.

require_relative "../../mila"

Mila::CSV.extend_core!
