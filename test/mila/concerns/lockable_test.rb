require_relative "../../test_helper"

module Mila
  class LockableTest < ::Minitest::Test
    include Support::Rescue

    class Paint
      include Mila::Lockable

      attr_accessor :color, :size, :age, :name, :description, :hue, :tint, :price, :finish
      attr_reader :label

      lock_writer :color, on: :lock_color!
      lock_writers :size, :age, on: :lock_dimensions!
      lock_writer :name, on: :lock_name!, message: "Custom error"
      lock_writer :description, on: :lock_with_return!
      lock_writer :hue, on: :lock_shade!
      lock_writer :tint, on: :lock_shade!
      lock_writer :label
      lock_writer :price, on: :sell!

      def sell!
        self.price = 5
        "sold"
      end

      def seal!(coats, with: "wax")
        self.finish = "#{coats} coats of #{with}"
      end

      lock_writer :finish, on: :seal!

      def lock_with_return!
        super
        "locked successfully"
      end

      def label=(value)
        @label = value.to_s.upcase
      end
    end

    class Varnish < Paint
      attr_accessor :weight

      lock_writer :weight, on: :lock_weight!

      def lock_color!
        @custom_lock_called = true
        super
      end

      def lock_name!
        "renamed"
      end

      def custom_lock_called?
        @custom_lock_called || false
      end
    end

    def subject
      @subject ||= Paint.new
    end

    def varnish
      @varnish ||= Varnish.new
    end

    def test_writes_before_lock
      subject.color = "blue"

      assert_equal "blue", subject.color
    end

    def test_reads_after_lock
      subject.color = "red"
      subject.lock_color!

      assert_equal "red", subject.color
    end

    def test_reads_nil_after_lock
      subject.lock_color!

      assert_nil subject.color
    end

    def test_raises_on_write_after_lock
      subject.lock_color!

      assert_raises(Lockable::LockedWriterError) { subject.color = "green" }
    end

    def test_raises_on_nil_write_after_lock
      subject.lock_color!

      assert_raises(Lockable::LockedWriterError) { subject.color = nil }
    end

    def test_keeps_value_after_rejected_write
      subject.color = "red"
      subject.lock_color!
      error_from { subject.color = "green" }

      assert_equal "red", subject.color
    end

    def test_lock_writers_locks_the_first_attribute
      subject.lock_dimensions!

      assert_raises(Lockable::LockedWriterError) { subject.size = 20 }
    end

    def test_lock_writers_locks_the_last_attribute
      subject.lock_dimensions!

      assert_raises(Lockable::LockedWriterError) { subject.age = 10 }
    end

    def test_lock_leaves_other_writers_alone
      subject.lock_color!
      subject.size = 20

      assert_equal 20, subject.size
    end

    def test_lock_leaves_other_instances_alone
      subject.lock_color!
      other = Paint.new
      other.color = "green"

      assert_equal "green", other.color
    end

    def test_lock_can_be_repeated
      subject.lock_color!
      subject.lock_color!

      assert_raises(Lockable::LockedWriterError) { subject.color = "green" }
    end

    def test_default_error_message_names_the_attribute
      subject.lock_color!
      error = error_from { subject.color = "blue" }

      assert_equal "#{Lockable::DEFAULT_ERROR_MESSAGE}: color", error.message
    end

    def test_custom_error_message
      subject.lock_name!
      error = error_from { subject.name = "Jane" }

      assert_equal "Custom error: name", error.message
    end

    def test_lock_method_can_be_overridden
      assert_equal "locked successfully", subject.lock_with_return!
    end

    def test_overridden_lock_method_still_locks
      subject.lock_with_return!

      assert_raises(Lockable::LockedWriterError) { subject.description = "changed" }
    end

    def test_own_lock_method_locks
      subject.sell!

      assert_raises(Lockable::LockedWriterError) { subject.price = 9 }
    end

    def test_own_lock_method_writes_before_it_locks
      subject.sell!

      assert_equal 5, subject.price
    end

    def test_own_lock_method_keeps_its_return_value
      assert_equal "sold", subject.sell!
    end

    def test_own_lock_method_declared_first_locks
      subject.seal!(2)

      assert_raises(Lockable::LockedWriterError) { subject.finish = "none" }
    end

    def test_own_lock_method_receives_its_arguments
      subject.seal!(2, with: "oil")

      assert_equal "2 coats of oil", subject.finish
    end

    def test_lock_method_without_a_body_returns_the_object
      assert_same subject, subject.lock_color!
    end

    def test_shared_lock_method_locks_the_first_declaration
      subject.lock_shade!

      assert_raises(Lockable::LockedWriterError) { subject.hue = 1 }
    end

    def test_shared_lock_method_locks_the_last_declaration
      subject.lock_shade!

      assert_raises(Lockable::LockedWriterError) { subject.tint = 1 }
    end

    def test_lock_writer_defaults_the_lock_method
      subject.lock_writer!

      assert_raises(Lockable::LockedWriterError) { subject.label = "x" }
    end

    def test_custom_writer_works_before_lock
      subject.label = "hello"

      assert_equal "HELLO", subject.label
    end

    def test_subclass_inherits_locks
      varnish.lock_color!

      assert_raises(Lockable::LockedWriterError) { varnish.color = "blue" }
    end

    def test_subclass_can_override_lock_method
      varnish.lock_color!

      assert_predicate varnish, :custom_lock_called?
    end

    def test_subclass_lock_method_without_super_locks
      varnish.lock_name!

      assert_raises(Lockable::LockedWriterError) { varnish.name = "x" }
    end

    def test_subclass_lock_method_without_super_keeps_its_return_value
      assert_equal "renamed", varnish.lock_name!
    end

    def test_subclass_declares_its_own_locks
      varnish.lock_weight!

      assert_raises(Lockable::LockedWriterError) { varnish.weight = 160 }
    end

    def test_locked_writer_error_is_a_standard_error
      assert_operator Lockable::LockedWriterError, :<, StandardError
    end
  end
end
