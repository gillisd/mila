module Mila
  ##
  # Lets a class declare attribute writers that can be locked per instance.
  # Calling a locked writer raises LockedWriterError.
  module Lockable
    DEFAULT_ERROR_MESSAGE = "This writer is no longer available as it has been explicitly locked".freeze

    ##
    # Raised when a locked writer is called.
    class LockedWriterError < StandardError
    end

    ##
    # The writers that replace the originals once an instance is locked.
    class WriterLock < Module
      def initialize(attributes, message:)
        super()
        attributes.each do |attribute|
          define_method(:"#{attribute}=") { |*| raise LockedWriterError, "#{message}: #{attribute}" }
        end
      end
    end

    ##
    # The instance method that puts a WriterLock in front of its receiver.
    class Latch < Module
      def initialize(name, writer_lock:)
        super()
        define_method(name) do |*args|
          super(*args) if defined?(super)
          singleton_class.prepend writer_lock
        end
      end
    end

    def self.included(base)
      base.extend ClassMethods
    end

    ##
    # The declarations available to a class that includes Lockable.
    module ClassMethods
      ##
      # Locks the writer of +attribute+ once the method named by +on+ is called.
      def lock_writer(attribute, on: :lock_writer!, message: DEFAULT_ERROR_MESSAGE)
        lock_writers(attribute, on:, message:)
      end

      ##
      # Locks the writers of +attributes+ once the method named by +on+ is called.
      def lock_writers(*attributes, on: :lock_writers!, message: DEFAULT_ERROR_MESSAGE)
        include Latch.new(on, writer_lock: WriterLock.new(attributes, message:))
      end
    end
  end
end
