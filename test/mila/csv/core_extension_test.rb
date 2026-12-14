require_relative "../../test_helper"

module Mila
  module CSV
    class CoreExtensionTest < ::Minitest::Test
      parallelize_me!

      def run_ruby(script, library: "mila")
        Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir, "-r", library, "-e", script)
      end

      def test_requiring_core_ext_patches_enumerables
        assert_equal "name\na\n", run_ruby(%(print [{ name: "a" }].to_csv), library: "mila/core_extension/csv")
      end

      def test_requiring_core_ext_loads_its_own_mila_over_another_on_the_load_path
        decoy = Pathname(Dir.mktmpdir)
        (decoy / "mila.rb").write("")
        script = %(print [{ name: "a" }].to_csv)
        command = [RbConfig.ruby, "-I", decoy.to_s, "-I", Testing.configuration.lib_dir.to_s]
        command += ["-r", "mila/core_extension/csv"]

        assert_equal "name\na\n", Shell.capture(*command, "-e", script)
      ensure
        FileUtils.rm_rf(decoy)
      end

      def test_requiring_core_ext_patches_lazy_collections
        assert_equal "name\na\n", run_ruby(%(print [{ name: "a" }].lazy.to_csv), library: "mila/core_extension/csv")
      end

      def test_referencing_mila_csv_leaves_enumerables_unpatched
        assert_equal "false", run_ruby("Mila::CSV::EnumerableMethods; print [{ a: 1 }].respond_to?(:to_csv_document)")
      end

      def test_patches_array
        script = 'Mila::CSV.extend_core!; print [{ name: "a" }].to_csv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_patches_hash
        assert_equal "id\n1\n", run_ruby("Mila::CSV.extend_core!; print({ id: 1 }.to_csv)")
      end

      def test_patches_struct
        assert_equal "x\n1\n", run_ruby("Mila::CSV.extend_core!; print Struct.new(:x).new(1).to_csv")
      end

      def test_patches_data
        assert_equal "x\n1\n", run_ruby("Mila::CSV.extend_core!; print Data.define(:x).new(x: 1).to_csv")
      end

      def test_patches_io
        script = 'Mila::CSV.extend_core!; print StringIO.new("a\n1\n").each_csv_record.first[:a]'

        assert_equal "1", run_ruby(script)
      end

      def test_patches_enumerable
        script = 'Mila::CSV.extend_core!; print [{ name: "a" }].each.to_tsv'

        assert_equal "name\na\n", run_ruby(script)
      end

      def test_patches_enumerable_once
        script = "2.times { Mila::CSV.extend_core! }; print Enumerable.ancestors.count(Mila::CSV::EnumerableMethods)"

        assert_equal "1", run_ruby(script)
      end

      def test_patches_array_once
        script = "Mila::CSV.extend_core!; once = Array.ancestors; Mila::CSV.extend_core!; print once == Array.ancestors"

        assert_equal "true", run_ruby(script)
      end

      def test_keeps_flat_rows
        script = "Mila::CSV.extend_core!; print [1, 20].to_csv"

        assert_equal "1,20\n", run_ruby(script)
      end

      def test_keeps_flat_row_options
        script = 'Mila::CSV.extend_core!; print [1, 20].to_csv(col_sep: ";")'

        assert_equal "1;20\n", run_ruby(script)
      end

      def test_keeps_csv_row_options
        script = 'Mila::CSV.extend_core!; print CSV::Row.new([:a, :b], [1, 2]).to_csv(row_sep: "\\r\\n").inspect'

        assert_equal '"1,2\\r\\n"', run_ruby(script)
      end

      def test_keeps_flat_row_csv_options
        script = 'Mila::CSV.extend_core!; print ["a", "b"].to_csv(force_quotes: true)'

        assert_equal "\"a\",\"b\"\n", run_ruby(script)
      end

      def test_keeps_csv_tables
        script = "Mila::CSV.extend_core!; print [{ id: 1, total: 20 }].to_csv_table.to_csv"

        assert_equal "id,total\n1,20\n", run_ruby(script)
      end

      def test_keeps_empty_arrays_empty
        script = "Mila::CSV.extend_core!; print [].to_csv.inspect"

        assert_equal '""', run_ruby(script)
      end

      def test_is_not_eager_loaded
        script = "Mila::LOADER.eager_load; print Enumerable.method_defined?(:to_tsv)"

        assert_equal "false", run_ruby(script)
      end
    end
  end
end
