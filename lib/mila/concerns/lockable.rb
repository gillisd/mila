module Mila
  # Lockable lets an object refuse further writes to chosen attributes.
  #
  # ```
  # class Order
  #   include Mila::Lockable
  #
  #   attr_accessor :total
  #
  #   lock_writer :total, on: :finalize!
  # end
  #
  # order = Order.new
  # order.total = 20
  # order.finalize!
  # order.total      # => 20
  # order.total = 35 # => raises Mila::Lockable::LockedWriterError
  # ```
  #
  module Lockable
    DEFAULT_ERROR_MESSAGE = "This writer is no longer available as it has been explicitly locked".freeze

    # Raised when a locked writer is called.
    #
    # ```
    # begin
    #   order.total = 35
    # rescue Mila::Lockable::LockedWriterError => e
    #   e.message # => "This writer is no longer available as it has been explicitly locked: total"
    # end
    # ```
    #
    class LockedWriterError < StandardError
    end

    # WriterLock is a module of writers that raise LockedWriterError.
    #
    # ```
    # Account = Struct.new(:balance)
    # account = Account.new(100)
    #
    # account.singleton_class.prepend Mila::Lockable::WriterLock.new([:balance], message: "Closed")
    # account.balance = 0 # => raises Mila::Lockable::LockedWriterError: Closed: balance
    # ```
    #
    class WriterLock < Module
      # Returns a module that defines a raising writer for each of the `attributes`.
      #
      # ```
      # lock = Mila::Lockable::WriterLock.new([:balance, :owner], message: "Closed")
      # lock.instance_methods # => [:balance=, :owner=]
      # ```
      def initialize(attributes, message:)
        super()
        attributes.each do |attribute|
          define_method(:"#{attribute}=") { |*| raise LockedWriterError, "#{message}: #{attribute}" }
        end
      end
    end

    # Latch is a module with a single method that locks the object it is called on.
    #
    # ```
    # Account = Struct.new(:balance)
    # lock = Mila::Lockable::WriterLock.new([:balance], message: "Closed")
    # Account.include Mila::Lockable::Latch.new(:close!, writer_lock: lock)
    #
    # account = Account.new(100)
    # account.close!
    # account.balance = 0 # => raises Mila::Lockable::LockedWriterError: Closed: balance
    # ```
    #
    class Latch < Module
      # Returns a module that defines `name` as the method that applies `writer_lock`.
      #
      # ```
      # latch = Mila::Lockable::Latch.new(:close!, writer_lock: lock)
      # latch.instance_methods # => [:close!]
      # ```
      def initialize(name, writer_lock:)
        super()
        define_method(name) do |*args|
          super(*args) if defined?(super)
          singleton_class.prepend writer_lock
        end
      end
    end

    def self.included(base) # :nodoc:
      base.extend ClassMethods
    end

    module ClassMethods
      # Locks the writer of `attribute` once the method named by `on` is called.
      #
      # ```
      # class Order
      #   include Mila::Lockable
      #
      #   attr_accessor :total
      #
      #   lock_writer :total, on: :finalize!
      # end
      #
      # order = Order.new
      # order.total = 20
      # order.finalize!
      # order.total = 35 # => raises Mila::Lockable::LockedWriterError
      # ```
      #
      # Only the object that was locked is affected.
      #
      # ```
      # Order.new.total = 35 # => 35
      # ```
      #
      # Without `on` the locking method is called `lock_writer!`. The `message` is the start
      # of the error message.
      #
      # ```
      # class Draft
      #   include Mila::Lockable
      #
      #   attr_accessor :title
      #
      #   lock_writer :title, message: "Published"
      # end
      #
      # draft = Draft.new
      # draft.lock_writer!
      # draft.title = "Hello" # => raises Mila::Lockable::LockedWriterError: Published: title
      # ```
      def lock_writer(attribute, on: :lock_writer!, message: DEFAULT_ERROR_MESSAGE)
        lock_writers(attribute, on:, message:)
      end

      # Locks the writers of all `attributes` once the method named by `on` is called.
      #
      # ```
      # class Order
      #   include Mila::Lockable
      #
      #   attr_accessor :currency, :note
      #
      #   lock_writers :currency, :note, on: :ship!, message: "Shipped orders are final"
      # end
      #
      # order = Order.new
      # order.currency = "USD"
      # order.ship!
      # order.currency         # => "USD"
      # order.note = "Fragile" # => raises Mila::Lockable::LockedWriterError: Shipped orders are final: note
      # ```
      #
      # Without `on` the locking method is called `lock_writers!`.
      def lock_writers(*attributes, on: :lock_writers!, message: DEFAULT_ERROR_MESSAGE)
        include Latch.new(on, writer_lock: WriterLock.new(attributes, message:))
      end
    end
  end
end
