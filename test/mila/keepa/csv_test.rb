require_relative "../../test_helper"

module Mila
  module Keepa
    class CSVTest < ::Minitest::Test
      include ::Mila::Testing::Support
      extend ::Mila::Testing::Support::Fixtures

      subject do
        fixture = load_fixture "keepacache.json", format: :string
        Response
          .parse(fixture)
          .product
          .csv
      end

      def test_is_array
        assert_instance_of Array, subject
      end

      def test_size_34
        assert_equal 36, subject.size
      end

      def test_index_1
        assert_equal 24, subject[1].size
      end

      def test_self_from_keepa
        subject.

      end
    end
  end
end
