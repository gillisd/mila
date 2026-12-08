require_relative "../../test_helper"

module Mila
  class LockableDeclarationTest < ::Minitest::Test
    include Support::Rescue

    def klass
      @klass ||= Class.new do
        include Mila::Lockable

        attr_accessor :total
      end
    end

    def locked_order
      klass.lock_writer :total
      klass.new.tap(&:lock_writers!)
    end

    def test_lock_writers_rejects_an_attribute_without_a_writer
      assert_equal "Cannot lock totl=: #{klass} defines no such writer",
                   error_from { klass.lock_writers :totl, on: :ship! }.message
    end

    def test_a_custom_trigger_the_class_never_defines_is_not_callable
      klass.lock_writers :total, on: :ship!

      assert_kind_of(NoMethodError, error_from { klass.new.ship! })
    end

    def test_an_undefined_custom_trigger_names_itself_when_called
      klass.lock_writers :total, on: :ship!

      assert_equal "#{klass}#ship! is a lock trigger that #{klass} never defines",
                   error_from { klass.new.ship! }.message
    end

    def test_lock_writers_rejects_a_declaration_without_attributes
      assert_equal "lock_writers needs at least one attribute", error_from { klass.lock_writers on: :ship! }.message
    end

    def test_writer_locks_cannot_be_changed_from_outside
      assert_predicate klass.writer_locks, :frozen?
    end

    def test_lock_writer_locks_on_lock_writers!
      assert_kind_of(Mila::Lockable::LockedWriterError, error_from { locked_order.total = 1 })
    end

    def test_writers_stay_open_when_the_locking_method_raises
      klass.lock_writer :total, on: :finalize!
      klass.define_method(:finalize!) { raise "declined" }
      order = klass.new.tap { |o| error_from { o.finalize! } }

      assert_equal 5, (order.total = 5)
    end

    def test_dup_of_a_locked_object_is_unlocked
      assert_equal 5, (locked_order.dup.total = 5)
    end

    def test_clone_of_a_locked_object_stays_locked
      assert_kind_of(Mila::Lockable::LockedWriterError, error_from { locked_order.clone.total = 5 })
    end

    def test_default_lock_method_returns_the_object
      klass.lock_writer :total
      order = klass.new

      assert_same order, order.lock_writers!
    end
  end
end
