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
    # The start of the error message of a writer that was locked without a `message`.
    #
    # ```
    # Mila::Lockable::DEFAULT_ERROR_MESSAGE # => "This writer is no longer available as it has been explicitly locked"
    # ```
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
    class LockedWriterError < Error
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
    # Account.prepend Mila::Lockable::Latch.new(:close!, writer_lock: lock)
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
        @name = name
        define_method(name) do |*args, **options, &block|
          result = defined?(super) ? super(*args, **options, &block) : self
          singleton_class.prepend writer_lock unless frozen?
          result
        end
      end

      def prepend_features(base) # :nodoc:
        owner = base.ancestors.grep_v(Latch).find { it.method_defined?(@name, false) || private_in?(it) }
        owner && private_in?(owner) ? private(@name) : public(@name)
        super
      end

      private

      def private_in?(owner)
        owner.private_method_defined?(@name, false)
      end
    end

    # Backstop is a module with a single method that returns its receiver, for the locking method
    # of a class to call as `super`.
    #
    # ```
    # class Account
    #   include Mila::Lockable::Backstop.new(:close!)
    #
    #   def close!
    #     super
    #     "closed"
    #   end
    # end
    #
    # Account.new.close! # => "closed"
    # ```
    #
    class Backstop < Module
      # Returns a module that defines `name` as a method that returns its receiver.
      #
      # ```
      # backstop = Mila::Lockable::Backstop.new(:close!)
      # backstop.instance_methods # => [:close!]
      # ```
      def initialize(name)
        super()
        define_method(name) { |*, **| self }
      end
    end

    def self.included(base) # :nodoc:
      base.extend ClassMethods
    end

    # ClassMethods are the class methods of the classes that include Lockable.
    #
    # ```
    # class Order
    #   include Mila::Lockable
    # end
    #
    # Order.respond_to?(:lock_writer)  # => true
    # Order.respond_to?(:lock_writers) # => true
    # ```
    #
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
      #
      # Order.new.total = 35 # => 35
      #
      # class Invoice
      #   include Mila::Lockable
      #
      #   attr_accessor :balance
      #
      #   lock_writer :balance, on: :pay!
      #
      #   def pay!
      #     self.balance = 0
      #     "paid"
      #   end
      # end
      #
      # invoice = Invoice.new
      # invoice.pay!        # => "paid"
      # invoice.balance     # => 0
      # invoice.balance = 5 # => raises Mila::Lockable::LockedWriterError
      #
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
      #
      # class Refund
      #   include Mila::Lockable
      #
      #   attr_accessor :amount, :reason
      #
      #   lock_writers :amount, :reason
      # end
      #
      # refund = Refund.new
      # refund.lock_writers!
      # refund.amount = 5 # => raises Mila::Lockable::LockedWriterError
      # ```
      def lock_writers(*attributes, on: :lock_writers!, message: DEFAULT_ERROR_MESSAGE)
        include Backstop.new(on) unless method_defined?(on) || private_method_defined?(on)
        prepend Latch.new(on, writer_lock: WriterLock.new(attributes, message:))
      end

      def method_added(method_name) # :nodoc:
        super
        ancestors
          .grep(Latch)
          .select { it.method_defined?(method_name, false) }
          .each { prepend it }
      end
    end
  end
end
