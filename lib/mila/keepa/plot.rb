module Mila
  module Keepa
    class Plot < Data.define(series)
      def to_plot

      end
    end
  #   # def initialize(
  #   #
  #   # end
  #   Open3("keepaclient", "B0GSJ5HZCR")
  #     .lines
  #     .tap(&:shift)
  #     .join("\n")
  #     .then { F[it] }
  #     .payload
  #     .products
  #     .first
  #     .csv
  #     .first
  #     .each_slice(2)
  #     .map { |kt, cents|
  #     F[ts: kt.to_normal.then {
  #       Time.at(it).strftime("%Y%m%d")
  #     }, price: Money.new(cents, :usd)]
  #   }
  #     .then { |timeser|
  #       timeser.map(&:to_h)
  #              .to_csv
  #              .then { YouPlot::DSV.parse(it, ",", true, false) }
  #              .then { YouPlot::Backends::UnicodePlot.line(it, YouPlot::Parameters.new(color: :green, ylim: [0, timeser.max_by(&:price).price])) }
  #              .render
  #     }
  end
end
