require_relative "../../test_helper"

module Mila
  module Testing
    class SupportTest < ::Minitest::Test
      include Testing::Support

      subject { Object.new }

      class Greeting < ::Minitest::Test
        include Testing::Support

        subject { name.upcase }
      end

      class Absence < ::Minitest::Test
        include Testing::Support

        subject { tally.push(nil).last }

        def tally
          @tally ||= []
        end
      end

      def test_subject_runs_in_the_test
        assert_equal "HELLO", Greeting.new("hello").subject
      end

      def test_subject_memoizes_nil
        absence = Absence.new("absence")
        2.times { absence.subject }

        assert_equal [nil], absence.tally
      end

      def test_subject
        assert_instance_of Object, subject
      end

      def test_subject_is_memoized
        assert_same subject, subject
      end

      def test_subject_is_per_instance
        refute_same subject, self.class.new(name).subject
      end
    end
  end
end
