module Mila
  module Testing
    ##
    # Declarations for test classes and for the module that knows where a
    # project's tests live.
    module Support
      def self.included(base)
        base.extend(ClassMethods)
      end

      ##
      # The declarations available to whatever includes Support.
      module ClassMethods
        ##
        # Defines a +subject+ instance method that memoizes what +block+ returns.
        def subject(&block)
          reader = Module.new do
            define_method(:subject) { @subject ||= block.call } # rubocop:disable Performance/RedundantBlockCall
          end
          include reader
        end

        ##
        # Declares +dir+ as the directory holding the tests and, from it, the
        # directories of DirMethods.
        def test_root_dir(dir)
          root = Pathname(dir).expand_path
          reader = Module.new do
            define_method(:test_root_dir) { root }
          end
          extend reader
          extend DirMethods
        end
      end

      ##
      # The directories of a project, relative to its test directory.
      module DirMethods
        def test_dir
          test_root_dir
        end

        def support_dir
          test_dir / "support"
        end

        def fixture_dir
          support_dir / "fixtures"
        end

        def root_dir
          test_dir.parent
        end

        def lib_dir
          root_dir / "lib"
        end

        def lib_entrypoint
          lib_dir.join("mila").to_s
        end
      end
    end
  end
end
