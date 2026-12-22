require_relative "../../test_helper"

module Mila
  module CSV
    class CoreExtensionTest < ::Minitest::Test
      parallelize_me!

      def run_ruby(script, library: "mila/core_extension/csv")
        Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir.to_s, "-r", library, "-e", script)
      end

      def test_requiring_mila_adds_no_csv_methods
        script = "Mila::LOADER.eager_load; print Enumerable.method_defined?(:to_tsv)"
        output = run_ruby(script, library: "mila")

        assert_equal "false", output
      end

      def test_patches_array
        output = run_ruby('print [{ name: "a" }].to_csv')

        assert_equal "name\na\n", output
      end

      def test_patches_enumerable
        output = run_ruby('print [{ name: "a" }].each.to_tsv')

        assert_equal "name\na\n", output
      end

      def test_patches_lazy_collections
        output = run_ruby('print [{ name: "a" }].lazy.to_csv')

        assert_equal "name\na\n", output
      end

      def test_patches_hash
        output = run_ruby("print({ id: 1 }.to_csv)")

        assert_equal "id\n1\n", output
      end

      def test_patches_struct
        output = run_ruby("print Struct.new(:x).new(1).to_csv")

        assert_equal "x\n1\n", output
      end

      def test_patches_data
        output = run_ruby("print Data.define(:x).new(x: 1).to_csv")

        assert_equal "x\n1\n", output
      end

      def test_patches_string
        output = run_ruby('print "a\n1\n".each_csv_record.first[:a]')

        assert_equal "1", output
      end

      def test_patches_stringio
        output = run_ruby('print StringIO.new("a\n1\n").each_csv_record.first[:a]')

        assert_equal "1", output
      end

      def test_patches_pathname
        script = 'require "tmpdir"; path = Pathname(Dir.mktmpdir) / "a.csv"; path.write("a\n1\n"); ' \
                 "print path.each_csv_record.first[:a]"
        output = run_ruby(script)

        assert_equal "1", output
      end

      def test_patches_io
        output = run_ruby('r, w = IO.pipe; w.write("a\n1\n"); w.close; print r.each_csv_record.first[:a]')

        assert_equal "1", output
      end

      def test_keeps_flat_rows
        output = run_ruby("print [1, 20].to_csv")

        assert_equal "1,20\n", output
      end

      def test_keeps_flat_row_options
        output = run_ruby('print [1, 20].to_csv(col_sep: ";")')

        assert_equal "1;20\n", output
      end

      def test_keeps_csv_row_options
        script = 'print CSV::Row.new([:a, :b], [1, 2]).to_csv(row_sep: "\\r\\n").inspect'
        output = run_ruby(script)

        assert_equal '"1,2\\r\\n"', output
      end

      def test_keeps_empty_arrays_empty
        output = run_ruby("print [].to_csv.inspect")

        assert_equal '""', output
      end

      def test_keeps_the_fields_of_a_csv_row
        output = run_ruby("print CSV::Row.new(%w[a b], [{ x: 1 }, 2]).to_csv")

        assert_equal "{x: 1},2\n", output
      end

      def test_keeps_the_fields_of_a_csv_row_as_a_string
        output = run_ruby("print CSV::Row.new(%w[a b], [{ x: 1 }, 2]).to_s")

        assert_equal "{x: 1},2\n", output
      end

      def test_keeps_the_fields_of_a_csv_table
        script = "print CSV::Table.new([CSV::Row.new(%w[a b], [[1], 2])]).to_csv(write_headers: false)"
        output = run_ruby(script)

        assert_equal "[1],2\n", output
      end

      def test_keeps_the_fields_of_a_csv_table_as_a_string
        output = run_ruby("print CSV::Table.new([CSV::Row.new(%w[a b], [[1], 2])]).to_s")

        assert_equal "a,b\n[1],2\n", output
      end
    end
  end
end
