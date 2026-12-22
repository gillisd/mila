require "json"

module Mila
  # CoreExtension holds the methods that the refinements of Mila::Refinements add to classes of Ruby.
  #
  # ```
  # using Mila::Refinements::String
  #
  # "0.0.1".increment_version # => "0.0.2"
  # ```
  #
  module CoreExtension
    # StringMethods are the methods that `using Mila::Refinements::String` adds to `String`.
    #
    # ```
    # using Mila::Refinements::String
    #
    # "price_history".camelize # => "PriceHistory"
    # ```
    #
    module StringMethods
      # Returns the string in upper camel case, or in lower camel case when `first_letter` is `:lower`.
      #
      # ```
      # "price_history".camelize                       # => "PriceHistory"
      # "price_history".camelize(first_letter: :lower) # => "priceHistory"
      # "mila/shell".camelize                          # => "Mila::Shell"
      # ```
      def camelize(first_letter: :upper)
        Inflection.camelize(self, first_letter:)
      end

      # Returns the string in snake case.
      #
      # ```
      # "PriceHistory".underscore # => "price_history"
      # "tokensLeft".underscore   # => "tokens_left"
      # "HTTPClient".underscore   # => "http_client"
      # "Token2Count".underscore  # => "token2_count"
      # "Mila::Shell".underscore  # => "mila/shell"
      # ```
      def underscore
        Inflection.underscore(self)
      end

      # Replaces underscores with dashes.
      #
      # ```
      # "price_history".dasherize # => "price-history"
      # ```
      def dasherize
        tr("_", "-")
      end

      # Returns the words of a snake case string capitalized.
      #
      # ```
      # "price_history".titleize # => "Price History"
      # ```
      def titleize
        split("_").map(&:capitalize).join(" ")
      end

      # Returns the string as a `Pathname`.
      #
      # ```
      # "lib/mila.rb".to_pathname         # => #<Pathname:lib/mila.rb>
      # "lib/mila.rb".to_pathname.extname # => ".rb"
      # ```
      def to_pathname
        ::Pathname.new(self)
      end

      # Parses the string as JSON with symbols as keys.
      #
      # ```
      # '{"id": 1, "tags": ["a"]}'.parse_json # => {id: 1, tags: ["a"]}
      # ```
      def parse_json
        ::JSON.parse(self, symbolize_names: true)
      end

      # Returns the version with its last component incremented.
      #
      # ```
      # "0.0.1".increment_version    # => "0.0.2"
      # "1.2.9".increment_version    # => "1.2.10"
      # "2".increment_version        # => "3"
      # "1.2.010".increment_version  # => "1.2.11"
      # "1.2.beta".increment_version # => raises ArgumentError, "invalid value for Integer(): \"beta\""
      # ```
      def increment_version
        components = split(".")
        components[-1] = (Integer(components[-1], 10) + 1).to_s
        components.join(".")
      end
    end
  end
end
