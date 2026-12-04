module Mila
  module Testing
    module Support
      def self.included(base)
        base.extend(ClassMethods)
        base.create_test_root_dir_meth(base)
        base.create_subject_meth(base, name: :subject)
      end

      module ClassMethods
        def create_subject_meth(base, name:)
          writer_mod = Module.new do |writer_mod|
            # rubocop:disable-next Style/ItBlockParameter
            writer_mod.define_method name do |&block|
              reader_mod = Module.new do |reader_mod|
                reader_mod.define_method name do
                  ivar_name = :"@#{name}"
                  unless (memoized = instance_variable_get(ivar_name))
                    memoized = block.call
                    instance_variable_set ivar_name, memoized
                  end
                  memoized
                end
              end
              base.include reader_mod
            end
          end
          base.extend(writer_mod)
        end

        def create_test_root_dir_meth(base)
          writer_mod = Module.new do |writer_mod|
            # rubocop:disable-next Style/ItBlockParameter
            writer_mod.define_method :test_root_dir do |dir|
              dir = Pathname(dir).expand_path
              reader_mod = Module.new do |reader_mod|
                reader_mod.define_method :test_root_dir do
                  dir
                end
              end
              base.extend reader_mod
              base.extend DirMethods
            end
          end
          base.extend(writer_mod)
        end
      end

      module DirMethods
        # silence rubymine and type checks
        # rubocop:disable-next Lint/UselessMethodDefinition
        def test_root_dir
          super
        end

        alias test_dir test_root_dir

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
