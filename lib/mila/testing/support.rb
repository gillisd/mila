module Mila
  # Testing holds what helps a project test itself.
  #
  # ```
  # class OrderTest < Minitest::Test
  #   include Mila::Testing::Support
  #
  #   subject { Order.new(total: 20) }
  # end
  # ```
  #
  module Testing
    # Support gives tests a memoized `subject` and gives a project the paths of its directories.
    #
    # ```
    # # test/test_helper.rb
    # module Support
    #   include Mila::Testing::Support
    #
    #   test_root_dir __dir__
    # end
    #
    # Support.fixture_dir # => #<Pathname:/project/test/support/fixtures>
    #
    # class OrderTest < Minitest::Test
    #   include Mila::Testing::Support
    #
    #   subject { Order.new(total: 20) }
    #
    #   def test_total
    #     assert_equal 20, subject.total
    #   end
    # end
    # ```
    #
    module Support
      def self.included(base) # :nodoc:
        base.extend(ClassMethods)
      end

      # ClassMethods are the class methods of the classes and modules that include Support.
      #
      # ```
      # class OrderTest < Minitest::Test
      #   include Mila::Testing::Support
      # end
      #
      # OrderTest.respond_to?(:subject)       # => true
      # OrderTest.respond_to?(:test_root_dir) # => true
      # ```
      #
      module ClassMethods
        # Defines a `subject` method that returns what the block returns.
        #
        # ```
        # class OrderTest < Minitest::Test
        #   include Mila::Testing::Support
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

        # Declares the directory that holds the tests of a project, adds the methods of DirMethods
        # and gives the project a Fixtures module that reads from its fixture directory.
        #
        # ```
        # module Support
        #   include Mila::Testing::Support
        #
        #   test_root_dir "/project/test"
        # end
        #
        # Support.test_root_dir # => #<Pathname:/project/test>
        # Support.fixture_dir   # => #<Pathname:/project/test/support/fixtures>
        # Support.root_dir      # => #<Pathname:/project>
        #
        # class OrderTest < Minitest::Test
        #   include Support::Fixtures
        # end
        #
        # OrderTest.new("test_total").fixture_dir # => #<Pathname:/project/test/support/fixtures>
        # ```
        def test_root_dir(dir)
          root = Pathname(dir).expand_path
          reader = Module.new do
            define_method(:test_root_dir) { root }
          end
          extend reader
          extend DirMethods

          const_set :Fixtures, Fixtures.at(fixture_dir)
        end
      end

      # DirMethods are the directories of a project that declared its `test_root_dir`.
      #
      # ```
      # module Support
      #   include Mila::Testing::Support
      #
      #   test_root_dir "/project/test"
      # end
      #
      # Support.test_dir       # => #<Pathname:/project/test>
      # Support.support_dir    # => #<Pathname:/project/test/support>
      # Support.fixture_dir    # => #<Pathname:/project/test/support/fixtures>
      # Support.root_dir       # => #<Pathname:/project>
      # Support.lib_dir        # => #<Pathname:/project/lib>
      # Support.lib_entrypoint # => "/project/lib/mila"
      # ```
      #
      module DirMethods
        # Returns the directory that holds the tests.
        #
        # ```
        # Support.test_dir # => #<Pathname:/project/test>
        # ```
        def test_dir
          test_root_dir
        end

        # Returns the directory that holds the test support files.
        #
        # ```
        # Support.support_dir # => #<Pathname:/project/test/support>
        # ```
        def support_dir
          test_dir / "support"
        end

        # Returns the directory that holds the fixtures.
        #
        # ```
        # Support.fixture_dir                    # => #<Pathname:/project/test/support/fixtures>
        # Support.fixture_dir.join("order.json") # => #<Pathname:/project/test/support/fixtures/order.json>
        # ```
        def fixture_dir
          support_dir / "fixtures"
        end

        # Returns the directory of the project.
        #
        # ```
        # Support.root_dir # => #<Pathname:/project>
        # ```
        def root_dir
          test_dir.parent
        end

        # Returns the directory that holds the code of the project.
        #
        # ```
        # Support.lib_dir # => #<Pathname:/project/lib>
        # ```
        def lib_dir
          root_dir / "lib"
        end

        # Returns the path to require mila from within the project.
        #
        # ```
        # Support.lib_entrypoint # => "/project/lib/mila"
        # ```
        def lib_entrypoint
          lib_dir.join("mila").to_s
        end
      end
    end
  end
end
