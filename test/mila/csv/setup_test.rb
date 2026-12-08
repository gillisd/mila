require_relative "../../test_helper"

module Mila
  module CSV
    class SetupTest < ::Minitest::Test
      def run_ruby(script)
        Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir, "-r", "mila", "-e", script)
      end

      def test_patches_array
        script = 'Mila::CSV::Setup; print [{ name: "a" }].to_csv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_patches_enumerable
        script = 'Mila::CSV::Setup; print [{ name: "a" }].each.to_tsv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_keeps_flat_rows
        script = "Mila::CSV::Setup; print [1, 20].to_csv"

        assert_equal "1,20\n", run_ruby(script)
      end

      def test_keeps_flat_row_options
        script = 'Mila::CSV::Setup; print [1, 20].to_csv(col_sep: ";")'

        assert_equal "1;20\n", run_ruby(script)
      end

      def test_keeps_csv_tables
        script = "Mila::CSV::Setup; print [{ id: 1, total: 20 }].to_csv_table.to_csv"

        assert_equal "id,total\n1,20\n", run_ruby(script)
      end

      def test_keeps_empty_arrays_empty
        script = "Mila::CSV::Setup; print [].to_csv.inspect"

        assert_equal '""', run_ruby(script)
      end

      def test_is_not_eager_loaded
        script = "Mila::LOADER.eager_load; print Enumerable.method_defined?(:to_tsv)"

        assert_equal "false", run_ruby(script)
      end
    end
  end
end
