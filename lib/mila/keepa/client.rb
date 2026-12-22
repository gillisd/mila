module Mila
  module Keepa
    # Client fetches products from Keepa with the `keepaclient` command line tool.
    #
    # ```
    # response = Mila::Keepa::Client.new.fetch_product_response("B0GSJ5HZCR")
    #
    # response.asin          # => "B0GSJ5HZCR"
    # response.product.title # => "Dungeon Crawler Carl: Deluxe Edition"
    # ```
    #
    class Client
      # Returns the Response for the product with the given ASIN.
      #
      # ```
      # response = Mila::Keepa::Client.new.fetch_product_response("B0GSJ5HZCR")
      #
      # response.asin        # => "B0GSJ5HZCR"
      # response.tokens_left # => 53590
      #
      # Mila::Keepa::Client.new.fetch_product_response("B0NOTREAL") # => raises Mila::Keepa::ReportedError: Unknown ASIN
      # ```
      def fetch_product_response(asin)
        begin
          answer = Shell.capture("keepaclient", asin)
          Response.parse(answer)
        rescue Shell::CommandError => e
          raise_reported_error(e.stdout)
          raise Error, e.message
        end
      end

      private

      def raise_reported_error(stdout)
        begin
          Response.parse(stdout.to_s)
        rescue ReportedError
          raise
        rescue Error
          nil
        end
      end
    end
  end
end
