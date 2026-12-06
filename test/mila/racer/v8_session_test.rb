require_relative "../../test_helper"

module Mila
  module Racer
    class V8SessionTest < ::Minitest::Test
      def subject
        @subject ||= V8Session.new.tap do
          it.eval_inline do
            <<~JS
              function add(a, b) { return a + b }
              function getId(obj) { return obj.id }
              function parseId(string) { return JSON.parse(string).id }
            JS
          end
        end
      end

      def test_context
        context = V8Session.new.context

        assert_instance_of MiniRacer::Context, context
      end

      def test_context_is_memoized
        session = V8Session.new

        assert_same session.context, session.context
      end

      def test_eval_inline_returns_the_result
        assert_equal(3, V8Session.new.eval_inline { "1 + 2" })
      end

      def test_eval_inline_rejects_a_second_body
        assert_raises(ArgumentError) { subject.eval_inline { "1" } }
      end

      def test_call
        assert_equal 3, subject.call(:add, 1, 2)
      end

      def test_call_with_string_name
        assert_equal 3, subject.call("add", 1, 2)
      end

      def test_call_with_hash
        assert_equal 7, subject.call(:getId, { id: 7 })
      end

      def test_call_with_json
        assert_equal 7, subject.call(:parseId, '{"id": 7}')
      end

      def test_call_unknown_function
        assert_raises(MiniRacer::RuntimeError) { subject.call(:missing) }
      end
    end
  end
end
