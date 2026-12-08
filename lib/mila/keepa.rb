module Mila
  # Keepa reads the product data of Keepa, the Amazon price tracker.
  #
  # ```
  # history = Mila::Keepa::ProductHistory.from_keepa([[8_373_840, 1999], nil, nil, nil])
  #
  # history.amazon.first.value         # => 1999
  # history.amazon.first.timestamp.utc # => 2026-12-03 04:00:00 UTC
  # ```
  #
  module Keepa
  end
end
