require "open3"
require_relative "../../test_helper"

module Mila
  class LockableInheritedMethodTest < ::Minitest::Test
    parallelize_me!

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

    class Etching
      include Mila::Lockable

      attr_accessor :plate, :proof

      lock_writer :plate, on: :bite!
      lock_writer :proof, on: :pull!

      def pull_from(other)
        other.pull!
      end

      def pull!
        "pulled"
      end
      protected :pull!

      def bite!
        "bitten"
      end
      private :bite!
    end

    module Signing
      def frame!
        "signed and #{super}"
      end
    end

    class Miniature < Portrait
      include Signing
    end

    def etching
      @etching ||= Etching.new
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
      return_value = portrait.send(:hang!)

      assert_equal "hung", return_value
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

    def test_lock_method_made_private_afterwards_stays_private
      refute_respond_to etching, :bite!
    end

    def test_lock_method_made_private_afterwards_locks
      etching.send(:bite!)

      assert_raises(Lockable::LockedWriterError) { etching.plate = "copper" }
    end

    def test_protected_lock_method_stays_protected
      assert_raises(NoMethodError) { etching.pull! }
    end

    def test_protected_lock_method_locks
      Etching.new.pull_from(etching)

      assert_raises(Lockable::LockedWriterError) { etching.proof = "first" }
    end

    def test_module_included_in_a_subclass_keeps_the_lock
      miniature = Miniature.new
      miniature.frame!

      assert_raises(Lockable::LockedWriterError) { miniature.border = "gilt" }
    end

    def test_lock_methods_are_defined_without_warnings
      script = <<~RUBY
        class Order
          include Mila::Lockable

          attr_accessor :total, :note

          def close! = "closed"

          lock_writer :total, on: :close!
          lock_writer :note, on: :ship!

          def ship! = "shipped"
        end

        Order.new.ship!
      RUBY

      lib_dir = Testing.configuration.lib_dir.to_s
      _, warnings, = Open3.capture3(RbConfig.ruby, "-w", "-I", lib_dir, "-r", "mila", "-e", script)

      assert_empty warnings
    end
  end
end
