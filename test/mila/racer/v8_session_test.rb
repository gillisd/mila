require "mini_racer"
require_relative "../../test_helper"

module Mila
  module Racer
    class V8SessionTest < ::Minitest::Test
      include Support::Rescue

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

      def test_eval_inline_raises_when_v8_fails_to_start
        MiniRacer::Context.stub(:new, ->(*) { raise MiniRacer::Error, "no v8" }) do
          assert_raises(MiniRacer::Error) { V8Session.new.eval_inline { "1" } }
        end
      end

      def test_call_raises_when_v8_fails_to_start
        MiniRacer::Context.stub(:new, ->(*) { raise MiniRacer::Error, "no v8" }) do
          assert_raises(MiniRacer::Error) { V8Session.new.call(:add, 1, 2) }
        end
      end

      def test_eval_inline_accepts_a_body_after_a_failed_one
        session = V8Session.new
        error_from { session.eval_inline { "function (" } }

        assert_equal(3, session.eval_inline { "1 + 2" })
      end

      def test_eval_inline_returns_the_result
        assert_equal(3, V8Session.new.eval_inline { "1 + 2" })
      end

      def test_eval_inline_rejects_a_second_body
        assert_raises(ArgumentError) { subject.eval_inline { "1" } }
      end

      def test_call
        result = subject.call(:add, 1, 2)

        assert_equal 3, result
      end

      def test_call_with_string_name
        result = subject.call("add", 1, 2)

        assert_equal 3, result
      end

      def test_call_with_hash
        result = subject.call(:getId, { id: 7 })

        assert_equal 7, result
      end

      def test_call_with_json
        result = subject.call(:parseId, '{"id": 7}')

        assert_equal 7, result
      end

      def test_call_unknown_function
        assert_raises(MiniRacer::RuntimeError) { subject.call(:missing) }
      end

      def test_eval_inline_without_a_block
        assert_kind_of(ArgumentError, error_from { V8Session.new.eval_inline })
      end

      def test_eval_inline_names_a_block_that_returns_no_source
        assert_equal "eval_inline needs JavaScript source, not nil",
                     error_from { V8Session.new.eval_inline { nil } }.message
      end
    end
  end
end
