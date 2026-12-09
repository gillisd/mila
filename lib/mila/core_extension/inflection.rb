module Mila
  module CoreExtension
    # Inflection converts words between snake case and camel case, as `ActiveSupport::Inflector` does with no
    # custom acronyms.
    #
    # ```
    # Mila::CoreExtension::Inflection.underscore("HTMLTidy")                      # => "html_tidy"
    # Mila::CoreExtension::Inflection.camelize("html_tidy")                       # => "HtmlTidy"
    # Mila::CoreExtension::Inflection.camelize("html_tidy", first_letter: :lower) # => "htmlTidy"
    # ```
    #
    module Inflection
      WORD_BOUNDARY = /(?<=[A-Z])(?=[A-Z][a-z])|(?<=[a-z\d])(?=[A-Z])/
      SEGMENT = %r{(?:_|(/))([a-z\d]*)}i

      # Returns the term in snake case.
      #
      # ```
      # Inflection.underscore("PriceHistory") # => "price_history"
      # Inflection.underscore("tokensLeft")   # => "tokens_left"
      # Inflection.underscore("HTTPClient")   # => "http_client"
      # Inflection.underscore("price-list")   # => "price_list"
      # Inflection.underscore("Mila::Shell")  # => "mila/shell"
      # ```
      def self.underscore(term)
        term.to_s
            .gsub("::", "/")
            .gsub(WORD_BOUNDARY, "_")
            .tr("-", "_")
            .downcase
      end

      # Returns the term in upper camel case, or in lower camel case when `first_letter` is `:lower`.
      #
      # ```
      # Inflection.camelize("price_history")                       # => "PriceHistory"
      # Inflection.camelize("price_history", first_letter: :lower) # => "priceHistory"
      # Inflection.camelize("mila/shell")                          # => "Mila::Shell"
      # Inflection.camelize("price", first_letter: :middle)        # raises ArgumentError
      # ```
      def self.camelize(term, first_letter: :upper)
        capitalize_first_letter(term.to_s, first_letter:)
          .gsub(SEGMENT) { "#{"::" if Regexp.last_match(1)}#{Regexp.last_match(2).capitalize}" }
      end

      def self.capitalize_first_letter(term, first_letter:)
        case first_letter
        when :upper then term.sub(/^[a-z\d]*/, &:capitalize)
        when :lower then term.sub(/^\w/, &:downcase)
        else raise ArgumentError, "first_letter must be :upper or :lower, not #{first_letter.inspect}"
        end
      end
      private_class_method :capitalize_first_letter
    end
  end
end
