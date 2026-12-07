module Mila
  module Minitest
    # MockRefutation adds `refute_mock` and `wont_verify`, the counterparts of the `assert_mock`
    # and `must_verify` of minitest-mock, to the tests that include it.
    #
    # ```
    # class CheckoutTest < Minitest::Test
    #   include Mila::Minitest::MockRefutation
    #
    #   def test_declined_card_is_not_charged
    #     gateway = Minitest::Mock.new
    #     gateway.expect(:charge, true, [20])
    #
    #     Checkout.new(gateway).pay(20, card: declined_card)
    #
    #     refute_mock gateway
    #   end
    # end
    # ```
    #
    # Include it in `Minitest::Test` to have it in every test and spec.
    #
    # ```
    # Minitest::Test.include Mila::Minitest::MockRefutation
    # ```
    #
    module MockRefutation
      def self.included(base) # :nodoc:
        super
        return unless defined?(::Minitest::Expectations)
        return if ::Minitest::Expectations.method_defined?(:wont_verify)

        ::Minitest::Expectations.infect_an_assertion :refute_mock, :wont_verify, :unary
      end

      # Fails unless the mock has an expectation that was not met, which proves that the code
      # under test did not make all the calls the mock expects.
      #
      # ```
      # mock = Minitest::Mock.new
      # mock.expect(:call, true)
      #
      # refute_mock mock # => true
      #
      # mock.call
      # refute_mock mock # => raises Minitest::Assertion: Expected mock to have unmet expectations, but all were met.
      # ```
      #
      # The `msg` is put in front of the failure message.
      #
      # ```
      # refute_mock mock, "should skip call" # => raises Minitest::Assertion: should skip call.
      # ```
      #
      # With minitest/spec loaded the same check is available as `wont_verify`.
      #
      # ```
      # _(mock).wont_verify
      # ```
      def refute_mock(mock, msg = nil)
        verified = begin
          mock.verify
        rescue MockExpectationError
          false
        end
        refute verified, message(msg) { "Expected mock to have unmet expectations, but all were met" }
      end
    end
  end
end
