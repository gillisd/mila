module Mila
  module Keepa
    # Client fetches products from Keepa. It needs the `keepaclient` command line tool.
    #
    # ```
    # response = Mila::Keepa::Client.new.fetch_product_response("B0GSJ5HZCR")
    #
    # response.asin          # => "B0GSJ5HZCR"
    # response.product.title # => "Dungeon Crawler Carl: Deluxe Edition"
    # ```
    #
    class Client
      include Shell

      # Returns the Response for the product with the given ASIN.
      #
      # ```
      # response = Mila::Keepa::Client.new.fetch_product_response("B0GSJ5HZCR")
      #
      # response.asin        # => "B0GSJ5HZCR"
      # response.tokens_left # => 53590
      # ```
      def fetch_product_response(asin)
        shellout(asin)
          .then { Response.parse(it) }
      end

      private

      def shellout(*cmd)
        capture "keepaclient", *cmd
      end
    end
  end
end
