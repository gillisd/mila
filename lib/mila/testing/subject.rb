module Mila
  module Testing
    # Subject gives tests a memoized `subject`.
    #
    # ```
    # class OrderTest < Minitest::Test
    #   include Mila::Testing::Subject
    #
    #   subject { Order.new(total: 20) }
    #
    #   def test_total
    #     assert_equal 20, subject.total
    #   end
    # end
    # ```
    #
    module Subject
      def self.included(base) # :nodoc:
        base.extend(ClassMethods)
      end

      # ClassMethods are the class methods of the classes and modules that include Subject.
      #
      # ```
      # class OrderTest < Minitest::Test
      #   include Mila::Testing::Subject
      # end
      #
      # OrderTest.respond_to?(:subject) # => true
      # ```
      #
      module ClassMethods
        # Defines a `subject` method that returns what the block returns, running the block once per test.
        #
        # ```
        # class OrderTest < Minitest::Test
        #   include Mila::Testing::Subject
        #
        #   subject { Order.new(total:) }
        #
        #   def total
        #     20
        #   end
        #
        #   def test_total
        #     assert_equal 20, subject.total
        #   end
        #
        #   def test_subject_is_memoized
        #     assert_same subject, subject
        #   end
        # end
        # ```
        def subject(&block) # rubocop:disable Naming/BlockForwarding
          reader = Module.new do
            define_method(:subject) do
              return @subject if defined?(@subject)

              @subject = instance_exec(&block) # rubocop:disable Naming/BlockForwarding
            end
          end
          include reader
        end
      end
    end
  end
end
