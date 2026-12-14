require_relative "../../test_helper"

module Mila
  module CoreExtension
    class PathnameMethodsTest < ::Minitest::Test
      parallelize_me!

      using Refinements::Pathname

      def subject
        @subject ||= ::Pathname.pwd
      end

      def test_to_pathname
        assert_same subject, subject.to_pathname
      end

      def test_self_home
        assert_equal Dir.home, ::Pathname.home.to_s
      end
    end
  end
end
