module Mila
  # Lockable lets an object refuse further writes to chosen attributes.
  #
  # ```
  # class Order
  #   include Mila::Lockable
  #
  #   attr_accessor :total
  #
  #   lock_writer :total
  # end
  #
  # order = Order.new
  # order.total = 20
  # order.lock_writers! # => order
  # order.total         # => 20
  # order.total = 35    # => raises Mila::Lockable::LockedWriterError
  # ```
  #
  module Lockable
    # The start of the error message of a writer that was locked without a `message`.
    #
    # ```
    # Mila::Lockable::DEFAULT_ERROR_MESSAGE # => "This writer is no longer available as it has been explicitly locked"
    # ```
    DEFAULT_ERROR_MESSAGE = "This writer is no longer available as it has been explicitly locked".freeze

    # The method that locks the writers when a declaration names no `on:`.
    #
    # ```
    # Mila::Lockable::DEFAULT_TRIGGER # => :lock_writers!
    # ```
    DEFAULT_TRIGGER = :lock_writers!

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

    DEFAULT_BACKSTOP = Backstop.new(DEFAULT_TRIGGER)
    private_constant :DEFAULT_BACKSTOP

    def self.included(base) # :nodoc:
      base.singleton_class.prepend ClassMethods
      base.singleton_class.prepend BracketForm if base.respond_to?(:[])
    end

    # BracketForm checks the triggers of a Struct or Data class when an instance is built with `[]`,
    # which does not go through `new`.
    #
    # ```
    # Point = Struct.new(:x) { include Mila::Lockable }
    # Point.lock_writer :x, on: :freeze!
    #
    # Point[1] # => raises ArgumentError: Point locks writers on freeze!, which Point never defines
    # ```
    #
    module BracketForm
      def [](...) # :nodoc:
        verify_triggers
        super
      end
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
      #   lock_writer :total
      # end
      #
      # order = Order.new
      # order.total = 20
      # order.lock_writers! # => order
      # order.total = 35    # => raises Mila::Lockable::LockedWriterError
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
      # draft.lock_writers!
      # draft.title = "Hello" # => raises Mila::Lockable::LockedWriterError: Published: title
      #
      # class Ticket
      #   include Mila::Lockable
      #
      #   attr_accessor :seat
      #
      #   lock_writer :seat, on: :print!
      # end
      #
      # Ticket.new # => raises ArgumentError: Ticket locks writers on print!, which Ticket never defines
      # ```
      def lock_writer(attribute, on: DEFAULT_TRIGGER, message: DEFAULT_ERROR_MESSAGE)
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
      #
      #   def ship! = "shipped"
      # end
      #
      # order = Order.new
      # order.currency = "USD"
      # order.ship!            # => "shipped"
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
      #
      # class Payout
      #   include Mila::Lockable
      #
      #   attr_accessor :amount
      #
      #   lock_writers :amont # => raises ArgumentError: Cannot lock amont=: Payout defines no such writer
      # end
      #
      # class Shipment
      #   include Mila::Lockable
      #
      #   attr_accessor :total
      #
      #   lock_writers :total, on: :finalise!
      #
      #   def finalize! = "final"
      # end
      #
      # Shipment.new # => raises ArgumentError: Shipment locks writers on finalise!, which Shipment never defines
      # ```
      def lock_writers(*attributes, on: DEFAULT_TRIGGER, message: DEFAULT_ERROR_MESSAGE)
        verify_declaration(attributes, message:)
        include DEFAULT_BACKSTOP if on == DEFAULT_TRIGGER && find_writer_locks(on).empty?
        latch on unless writer_locks.key?(on)
        locks = [*writer_locks.fetch(on, []), WriterLock.new(attributes, message:)].freeze
        @writer_locks = writer_locks.merge(on => locks).freeze
        forget_verified_triggers
      end

      # Returns the writer locks declared in the class, by the name of the method that applies them.
      #
      # ```
      # class Order
      #   include Mila::Lockable
      #
      #   attr_accessor :currency, :note
      #
      #   lock_writers :currency, :note, on: :ship!
      #
      #   def ship! = "shipped"
      # end
      #
      # Order.writer_locks.keys         # => [:ship!]
      # Order.writer_locks[:ship!].one? # => true
      # Order.writer_locks.frozen?      # => true
      # ```
      def writer_locks
        @writer_locks ||= {}.freeze
      end

      # Returns the writer locks that the method called `name` applies, inherited ones included.
      #
      # ```
      # class Parcel < Order
      #   attr_accessor :weight
      #
      #   lock_writer :weight, on: :ship!
      # end
      #
      # Parcel.find_writer_locks(:ship!).count # => 2
      # Parcel.find_writer_locks(:pack!)       # => []
      # ```
      def find_writer_locks(name)
        ancestors
          .grep(ClassMethods)
          .flat_map { it.writer_locks.fetch(name, []) }
      end

      # Returns a new instance, once every method named by `on` in the class's declarations is defined.
      # The first call checks them; later calls trust that check.
      #
      # ```
      # class Order
      #   include Mila::Lockable
      #
      #   attr_accessor :total
      #
      #   lock_writer :total, on: :ship!
      # end
      #
      # Order.new # => raises ArgumentError: Order locks writers on ship!, which Order never defines
      #
      # class Order
      #   def ship! = "shipped"
      # end
      #
      # Order.new.ship! # => "shipped"
      # ```
      def new(...)
        verify_triggers
        super
      end

      def method_added(method_name) # :nodoc:
        super
        latch method_name if !@latching && find_writer_locks(method_name).any?
      end

      protected

      def latched_hollow?(name)
        hollow_latches.include?(name)
      end

      private

      def forget_verified_triggers
        @triggers_verified = false
        subclasses.each { it.send(:forget_verified_triggers) } if respond_to?(:subclasses)
      end

      def latch(name)
        begin
          @latching = true
          install_latch(name)
        ensure
          @latching = false
        end
      end

      def install_latch(name)
        visibility = [:private, :protected].find { send(:"#{it}_method_defined?", name) } || :public
        record_latch(name)
        body = build_latch(name)
        remove_method(name) if defines_method?(name)
        define_method(name, &body)
        alias_method name, name
        send(visibility, name)
      end

      def defines_method?(name)
        method_defined?(name, false) || private_method_defined?(name, false)
      end

      def record_latch(name)
        others = hollow_latches - [name]
        @hollow_latches = (defines_method?(name) ? others : [*others, name]).freeze
      end

      def hollow_latches
        @hollow_latches ||= [].freeze
      end

      def verify_triggers
        return if @triggers_verified

        ancestors
          .grep(ClassMethods)
          .flat_map { it.writer_locks.keys }
          .uniq
          .each { verify_trigger(it) }
        @triggers_verified = true
      end

      def verify_trigger(name)
        return if ancestors.any? { defined_in?(it, name:) }

        raise ArgumentError, "#{self} locks writers on #{name}, which #{self} never defines"
      end

      def defined_in?(mod, name:)
        return false if mod.is_a?(ClassMethods) && mod.latched_hollow?(name)

        mod.method_defined?(name, false) || mod.private_method_defined?(name, false)
      end

      def verify_declaration(attributes, message:)
        raise ArgumentError, "lock_writers needs at least one attribute" if attributes.empty?
        raise ArgumentError, "message must be a String, not #{message.inspect}" unless message.is_a?(String)

        attributes.each { verify_writer(it) }
      end

      def verify_writer(attribute)
        writer = :"#{attribute}="
        return if method_defined?(writer) || private_method_defined?(writer)

        raise ArgumentError, "Cannot lock #{writer}: #{self} defines no such writer"
      end

      def build_latch(name)
        own = instance_method(name) if defines_method?(name)
        proc do |*args, **options, &block|
          result = own ? own.bind_call(self, *args, **options, &block) : super(*args, **options, &block)
          self.class.find_writer_locks(name).reverse_each { singleton_class.prepend it } unless frozen?
          result
        end
      end
    end
  end
end
