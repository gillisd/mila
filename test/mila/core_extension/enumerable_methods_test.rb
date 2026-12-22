require_relative "../../test_helper"

module Mila
  module CoreExtension
    class EnumerableMethodsTest < ::Minitest::Test
      parallelize_me!

      include Support::Rescue

      using Refinements::Enumerable

      Payment = Struct.new(:price)
      ExpandedPayment = Struct.new(:dollars, :cents)

      class GenericEnumerable
        include Enumerable

        def initialize(values = [1, 2, 3])
          @values = values
        end

        def each(&)
          @values.each(&)
        end
      end

      def test_pluck
        payments = [Payment.new(5), Payment.new(15), Payment.new(10)]
        prices = GenericEnumerable.new(payments).pluck(:price)

        assert_equal [5, 15, 10], prices
      end

      def test_pluck_on_an_empty_array
        prices = [].pluck(:price)

        assert_empty prices
      end

      def test_pluck_several_keys_on_an_empty_array
        amounts = [].pluck(:dollars, :cents)

        assert_empty amounts
      end

      def test_pluck_with_multiple_keys
        rows = [ExpandedPayment.new(5, 99), ExpandedPayment.new(15, 0), ExpandedPayment.new(10, 50)]
        amounts = GenericEnumerable.new(rows).pluck(:dollars, :cents)

        assert_equal [[5, 99], [15, 0], [10, 50]], amounts
      end

      def test_pluck_with_a_key_missing_from_some_elements
        names = [{ name: "David" }, { age: 9 }].pluck(:name)

        assert_equal ["David", nil], names
      end

      def test_pluck_with_multiple_keys_missing_from_some_elements
        amounts = [{ dollars: 5, cents: 99 }, { dollars: 10 }].pluck(:dollars, :cents)

        assert_equal [[5, 99], [10, nil]], amounts
      end

      def test_pluck_on_a_set
        ids = Set.new([{ id: 1 }, { id: 2 }]).pluck(:id)

        assert_equal [1, 2], ids
      end

      def test_pluck_on_an_enumerator
        ids = [{ id: 1 }, { id: 2 }].each.pluck(:id)

        assert_equal [1, 2], ids
      end

      def test_pluck_on_each_slice
        ids = [{ id: 1 }, { id: 2 }].each_slice(1).pluck(0).pluck(:id)

        assert_equal [1, 2], ids
      end

      def test_pluck_on_a_hash
        pairs = { a: 1, b: 2 }.pluck(0, 1)

        assert_equal [[:a, 1], [:b, 2]], pairs
      end

      def test_pluck_without_keys_raises
        assert_kind_of(ArgumentError, error_from { [{ id: 1 }].pluck })
      end

      def test_pluck_is_file_scoped
        assert_empty(EnumerableMethods.instance_methods & ::Enumerable.instance_methods)
      end
    end
  end
end
