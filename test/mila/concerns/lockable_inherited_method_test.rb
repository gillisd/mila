require_relative "../../test_helper"

module Mila
  class LockableInheritedMethodTest < ::Minitest::Test
    class Canvas
      attr_reader :stretched

      def stretch!
        @stretched = true
      end
    end

    module Framing
      def frame!
        "framed"
      end

      private

      def hang!
        "hung"
      end
    end

    class Portrait < Canvas
      include Framing
      include Mila::Lockable

      attr_accessor :sitter, :border, :wall

      lock_writer :sitter, on: :stretch!
      lock_writer :border, on: :frame!
      lock_writer :wall, on: :hang!
    end

    class Sketch
      include Mila::Lockable

      attr_accessor :line

      lock_writer :line, on: :ink!

      private

      def ink!
        "inked"
      end
    end

    def portrait
      @portrait ||= Portrait.new
    end

    def test_inherited_lock_method_still_runs
      portrait.stretch!

      assert portrait.stretched
    end

    def test_inherited_lock_method_locks
      portrait.stretch!

      assert_raises(Lockable::LockedWriterError) { portrait.sitter = "Ada" }
    end

    def test_included_lock_method_keeps_its_return_value
      assert_equal "framed", portrait.frame!
    end

    def test_private_lock_method_still_runs
      assert_equal "hung", portrait.send(:hang!)
    end

    def test_locked_writer_error_is_a_mila_error
      assert_operator Lockable::LockedWriterError, :<, Mila::Error
    end

    def test_frozen_object_runs_its_lock_method
      assert_equal "framed", portrait.freeze.frame!
    end

    def test_private_lock_method_stays_private
      refute_respond_to portrait, :hang!
    end

    def test_private_lock_method_locks
      portrait.send(:hang!)

      assert_raises(Lockable::LockedWriterError) { portrait.wall = "north" }
    end

    def test_own_private_lock_method_stays_private
      refute_respond_to Sketch.new, :ink!
    end

    def test_own_private_lock_method_locks
      sketch = Sketch.new
      sketch.send(:ink!)

      assert_raises(Lockable::LockedWriterError) { sketch.line = 1 }
    end
  end
end
