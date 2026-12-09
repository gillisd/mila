module Mila
  # Inflection converts words between snake case and camel case, as `ActiveSupport::Inflector` does with no
  # custom acronyms.
  #
  # ```
  # Mila::Inflection.underscore("HTMLTidy")                      # => "html_tidy"
  # Mila::Inflection.camelize("html_tidy")                       # => "HtmlTidy"
  # Mila::Inflection.camelize("html_tidy", first_letter: :lower) # => "htmlTidy"
  # ```
  #
  module Inflection
    WORD_BOUNDARY = /(?<=[A-Z])(?=[A-Z][a-z])|(?<=[a-z\d])(?=[A-Z])/
    SEGMENT = %r{(?:_|(/))([a-z\d]*)}i
    private_constant :WORD_BOUNDARY, :SEGMENT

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
      verify_first_letter(first_letter)
      case_first_letter(term.to_s, first_letter:)
        .gsub(SEGMENT) { "#{"::" if Regexp.last_match(1)}#{Regexp.last_match(2).capitalize}" }
    end

    # Raises ArgumentError unless `first_letter` is `:upper` or `:lower`.
    #
    # ```
    # Inflection.verify_first_letter(:lower)  # => nil
    # Inflection.verify_first_letter(:middle) # raises ArgumentError
    # ```
    def self.verify_first_letter(first_letter)
      return if [:upper, :lower].include?(first_letter)

      raise ArgumentError, "first_letter must be :upper or :lower, not #{first_letter.inspect}"
    end

    def self.case_first_letter(term, first_letter:)
      if first_letter == :upper
        term.sub(/^[a-z\d]*/, &:capitalize)
      else
        term.sub(/^\w/, &:downcase)
      end
    end
    private_class_method :case_first_letter
  end
end
