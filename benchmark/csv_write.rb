# Times writing 100,000 records of 8 fields to nowhere, against the csv gem writing the same values.
#
#   bundle exec ruby benchmark/csv_write.rb

require "benchmark"
require_relative "../lib/mila/core_extension/csv"

COUNT = 100_000
Order = Struct.new(:id, :sku, :buyer, :email, :total, :placed_on, :note, :paid)

hashes = Array.new(COUNT) do
  { id: it, sku: "SKU-#{it % 5000}", buyer: "Buyer, #{it % 977}", email: "b#{it}@example.com",
    total: (it * 37) % 100_000, placed_on: "2026-12-#{(it % 28) + 1}", note: "said \"ok\" #{it}", paid: it.even? }
end
structs = hashes.map { Order.new(**it) }
mixed = hashes.each_with_index.map { |hash, i| i.odd? ? hash.to_a.reverse.to_h : hash }

io = Pathname(File::NULL).open("w")
write_values = lambda do
  csv = CSV.new(io)
  csv << hashes.first.keys
  hashes.each { csv << it.values }
end

Benchmark.bm(24) do
  it.report("csv gem, values", &write_values)
  it.report("mila, same hashes") { hashes.write_csv(io) }
  it.report("mila, structs") { structs.write_csv(io) }
  it.report("mila, mixed key order") { mixed.write_csv(io) }
end
