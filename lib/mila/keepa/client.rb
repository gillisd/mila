module Mila
  module Keepa
    ##
    # Fetches products through the +keepaclient+ command line tool.
    class Client
      include Shell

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
