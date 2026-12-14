module Mila
  # CSV writes any hash, struct, data object or collection as CSV, and reads CSV records from any IO, string or
  # file.
  #
  # ```
  # using Mila::Refinements::CSV
  #
  # [{ id: 1, total: 20 }].to_csv                                # => "id,total\n1,20\n"
  # { id: 1, total: 20 }.to_csv                                  # => "id,total\n1,20\n"
  # $stdin.each_csv_record.select { it[:total].to_i > 10 }.write_csv($stdout)
  # ```
  #
  module CSV
  end
end
