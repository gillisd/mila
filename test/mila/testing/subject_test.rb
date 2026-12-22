require_relative "../../test_helper"

module Mila
  module Testing
    class SubjectTest < ::Minitest::Test
      parallelize_me!

      include Testing::Subject
      include ::Support::Rescue

      subject { Object.new }

      class Greeting < ::Minitest::Test
        include Testing::Subject

        subject { name.upcase }
      end

      class Absence < ::Minitest::Test
        include Testing::Subject

        subject { tally.push(nil).last }

        def tally
          @tally ||= []
        end
      end

      def test_subject_runs_in_the_test
        greeting = Greeting.new("hello")

        assert_equal "HELLO", greeting.subject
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
        other_test = self.class.new(name)

        refute_same subject, other_test.subject
      end

      def test_subject_without_a_block_raises_where_it_is_declared
        declaration = lambda do
          Class.new(::Minitest::Test) do
            include Testing::Subject

            subject
          end
        end
        error = error_from(&declaration)

        assert_equal "subject needs a block", error.message
      end
    end
  end
end
