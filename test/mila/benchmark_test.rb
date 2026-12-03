require_relative '../test_helper'

module Mila
  module Benchmark
    class BenchmarkTest < ::Minitest::Test
      include Support::Fixtures

      def test_json_parse
        assert true
      end

      def create_session
        session = Racer::V8Session.new
        session.eval_inline do
          <<~JS
             function parseJson(string) {
               return JSON.parse(string)
             }
            #{' '}
             function getIdFromString(string) {
               var obj = parseJson(string)

            }#{' '}
            function getId(obj) {
              return obj.id
            }
          JS
        end
        session
        # result = session.call(:parseJson, "{\"foo\": \"bar\"}")
      end

      def test_parse
        string = load_fixture "json_1.json", format: :string
        Benchmark.ips(3) do |x|
          x.report('stock') do
            JSON.parse(string, symbolize_names: true)
                .dig(:id)
          end
          session = create_session

          x.report('v8 parse & dig') do
            session.call(:getIdFromString, string)
          end

          hash = JSON.parse(string, symbolize_names: true)
          x.report('v8 dig') do
            session.call(:getId, hash)
          end
        end
      end
    end
  end
end
