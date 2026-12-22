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

    def test_new_names_a_custom_trigger_the_class_never_defines
      klass.lock_writers :total, on: :ship!

      assert_equal "#{klass} locks writers on ship!, which #{klass} never defines", error_from { klass.new }.message
    end

    def test_new_names_a_misspelled_trigger_next_to_the_real_method
      klass.lock_writers :total, on: :finalise!
      klass.define_method(:finalize!) { "final" }

      assert_equal "#{klass} locks writers on finalise!, which #{klass} never defines",
                   error_from { klass.new }.message
    end

    def test_new_of_a_subclass_names_an_inherited_trigger_it_never_defines
      klass.lock_writers :total, on: :ship!
      subclass = Class.new(klass)

      assert_equal "#{subclass} locks writers on ship!, which #{subclass} never defines",
                   error_from { subclass.new }.message
    end

    def test_new_of_a_subclass_accepts_a_trigger_the_subclass_defines
      klass.lock_writers :total, on: :ship!
      subclass = Class.new(klass) { def ship! = "shipped" }

      assert_instance_of subclass, subclass.new
    end

    def test_new_accepts_a_trigger_from_a_module_included_later
      klass.lock_writers :total, on: :frame!
      klass.include(Module.new { def frame! = "framed" })

      assert_instance_of klass, klass.new
    end

    def test_new_accepts_a_private_trigger
      klass.lock_writers :total, on: :seal!
      klass.define_method(:seal!) { "sealed" }
      klass.send(:private, :seal!)

      assert_instance_of klass, klass.new
    end

    def test_new_of_a_struct_names_a_custom_trigger_it_never_defines
      struct = Struct.new(:total) { include Mila::Lockable }
      struct.lock_writers :total, on: :ship!

      assert_equal "#{struct} locks writers on ship!, which #{struct} never defines", error_from { struct.new }.message
    end

    def test_brackets_of_a_struct_name_a_custom_trigger_it_never_defines
      struct = Struct.new(:total) { include Mila::Lockable }
      struct.lock_writers :total, on: :ship!

      assert_equal "#{struct} locks writers on ship!, which #{struct} never defines", error_from { struct[1] }.message
    end

    def test_new_names_a_trigger_declared_after_the_first_new
      klass.new
      klass.lock_writers :total, on: :ship!

      assert_equal "#{klass} locks writers on ship!, which #{klass} never defines", error_from { klass.new }.message
    end

    def test_brackets_of_a_data_class_name_a_custom_trigger_it_never_defines
      data = Data.define(:total) do
        include Mila::Lockable

        attr_writer :note
      end
      data.lock_writers :note, on: :ship!

      assert_equal "#{data} locks writers on ship!, which #{data} never defines", error_from { data[1] }.message
    end

    def test_new_of_a_subclass_names_a_trigger_its_parent_declares_later
      child = Class.new(klass)
      child.new
      klass.lock_writers :total, on: :ship!

      assert_kind_of(ArgumentError, error_from { child.new })
    end

    def test_lock_writers_rejects_a_message_that_is_not_text
      assert_equal "message must be a String, not nil", error_from { klass.lock_writers :total, message: nil }.message
    end

    def test_new_checks_the_triggers_once
      klass.lock_writer :total
      klass.new
      instance = klass.stub(:ancestors, -> { raise "checked again" }) { klass.new }

      assert_instance_of klass, instance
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
      order.total = 5

      assert_equal 5, order.total
    end

    def test_dup_of_a_locked_object_is_unlocked
      copy = locked_order.dup
      copy.total = 5

      assert_equal 5, copy.total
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
