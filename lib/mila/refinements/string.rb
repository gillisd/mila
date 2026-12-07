module Mila
  # Refinements holds the refinements that add the methods of Mila::Ext to classes of Ruby, in
  # the files that use them and nowhere else.
  #
  # ```
  # using Mila::Refinements::String
  #
  # "0.0.1".increment_version # => "0.0.2"
  # ```
  #
  module Refinements
    # Adds inflections and conversions to `String` in the file that uses it.
    #
    # ```
    # using Mila::Refinements::String
    #
    # "price_history".camelize  # => "PriceHistory"
    # "PriceHistory".underscore # => "price_history"
    # "price_history".dasherize # => "price-history"
    # "price_history".titleize  # => "Price History"
    # "lib/mila.rb".to_pathname # => #<Pathname:lib/mila.rb>
    # '{"id": 1}'.to_h          # => {id: 1}
    # "0.0.1".increment_version # => "0.0.2"
    # ```
    #
    # See Mila::Ext::StringMethods.
    module String
      refine ::String do
        import_methods Ext::StringMethods
      end
    end
  end
end
