module Mila
  module Lockable
    DEFAULT_ERROR_MESSAGE = "This writer is no longer available as it has been explicitly locked".freeze

    class LockedWriterError < StandardError
    end

    class WriterLock < Module
      def initialize(attributes, message:)
        super()
        attributes.each do |attribute|
          define_method(:"#{attribute}=") { |*| raise LockedWriterError, "#{message}: #{attribute}" }
        end
      end
    end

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
