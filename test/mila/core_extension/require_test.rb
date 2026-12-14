require_relative "../../test_helper"

module Mila
  module CoreExtension
    class RequireTest < ::Minitest::Test
      parallelize_me!

      def run_ruby(script, library:)
        Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir.to_s, "-r", library, "-e", script)
      end

      def test_enumerable_patches_every_enumerable
        script = "print [{ a: 1 }].each.pluck(:a).inspect"

        assert_equal "[1]", run_ruby(script, library: "mila/core_extension/enumerable")
      end

      def test_hash_patches_hash
        script = "print({ a: { b: 1 } }.deep_stringify_keys.inspect)"

        assert_equal '{"a" => {"b" => 1}}', run_ruby(script, library: "mila/core_extension/hash")
      end

      def test_string_patches_string
        assert_equal "PriceHistory", run_ruby('print "price_history".camelize', library: "mila/core_extension/string")
      end

      def test_json_patches_json
        script = %(print JSON.parse_symbolized('{"a": 1}').inspect)

        assert_equal "{a: 1}", run_ruby(script, library: "mila/core_extension/json")
      end

      def test_pathname_patches_pathname
        assert_equal "true", run_ruby("print Pathname.home.is_a?(Pathname)", library: "mila/core_extension/pathname")
      end

      def test_time_patches_time_and_datetime
        assert_equal "0", run_ruby("print Time.at_keepa_minute(0).to_keepa_minute", library: "mila/core_extension/time")
      end

      def test_csv_patches_enumerables
        assert_equal "a\n1\n", run_ruby("print [{ a: 1 }].to_csv", library: "mila/core_extension/csv")
      end

      def test_all_patches_everything
        script = 'print [{ a: 1 }].each.pluck(:a), "x_y".camelize, { a: { b: 1 } }.deep_stringify_keys, ' \
                 '[{ a: 1 }].to_csv, JSON.parse_symbolized("[1]"), Pathname.home.class, ' \
                 "Time.at_keepa_minute(0).to_keepa_minute"

        assert_equal %([1]XY{"a" => {"b" => 1}}a\n1\n[1]Pathname0), run_ruby(script, library: "mila/core_extension/all")
      end

      def test_time_patches_datetime
        script = "print DateTime.at_keepa_minute(0).to_keepa_minute"

        assert_equal "0", run_ruby(script, library: "mila/core_extension/time")
      end

      def test_pathname_patches_pathname_instances
        script = 'print Pathname("lib").to_pathname.is_a?(Pathname)'

        assert_equal "true", run_ruby(script, library: "mila/core_extension/pathname")
      end

      def test_requiring_mila_patches_nothing
        assert_equal "false", run_ruby("Mila::LOADER.eager_load; print [].respond_to?(:pluck)", library: "mila")
      end

      def test_loads_its_own_mila_over_another_on_the_load_path
        decoy = Pathname(Dir.mktmpdir)
        (decoy / "mila.rb").write("")
        command = [RbConfig.ruby, "-I", decoy.to_s, "-I", Testing.configuration.lib_dir.to_s]
        script = "print [{ a: 1 }].each.pluck(:a).inspect"

        assert_equal "[1]", Shell.capture(*command, "-r", "mila/core_extension/enumerable", "-e", script)
      ensure
        FileUtils.rm_rf(decoy)
      end
    end
  end
end
