require_relative "../../test_helper"

module Mila
  module CSV
    class SetupTest < ::Minitest::Test
      def run_ruby(script)
        Shell.capture(RbConfig.ruby, "-I", Support.lib_dir, "-r", "mila", "-e", script)
      end

      def test_patches_array
        script = 'Mila::CSV::Setup; print [{ name: "a" }].to_csv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_patches_enumerable
        script = 'Mila::CSV::Setup; print [{ name: "a" }].each.to_tsv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_is_not_eager_loaded
        script = "Mila::LOADER.eager_load; print Enumerable.method_defined?(:to_tsv)"

        assert_equal "false", run_ruby(script)
      end
    end
  end
end
