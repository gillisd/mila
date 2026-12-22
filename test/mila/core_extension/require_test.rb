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
        output = run_ruby(script, library: "mila/core_extension/enumerable")

        assert_equal "[1]", output
      end

      def test_hash_patches_hash
        script = "print({ a: { b: 1 } }.deep_stringify_keys.inspect)"
        output = run_ruby(script, library: "mila/core_extension/hash")

        assert_equal '{"a" => {"b" => 1}}', output
      end

      def test_string_patches_string
        output = run_ruby('print "price_history".camelize', library: "mila/core_extension/string")

        assert_equal "PriceHistory", output
      end

      def test_json_patches_json
        script = %(print JSON.parse_symbolized('{"a": 1}').inspect)
        output = run_ruby(script, library: "mila/core_extension/json")

        assert_equal "{a: 1}", output
      end

      def test_pathname_patches_pathname
        output = run_ruby("print Pathname.home.is_a?(Pathname)", library: "mila/core_extension/pathname")

        assert_equal "true", output
      end

      def test_keepa_patches_time
        script = "print Time.at_keepa_minute(0).to_keepa_minute"
        output = run_ruby(script, library: "mila/core_extension/keepa")

        assert_equal "0", output
      end

      def test_all_patches_everything
        script = 'print [{ a: 1 }].each.pluck(:a), "x_y".camelize, { a: { b: 1 } }.deep_stringify_keys, ' \
                 '[{ a: 1 }].to_csv, JSON.parse_symbolized("[1]"), Pathname.home.class, ' \
                 "Time.at_keepa_minute(0).to_keepa_minute"
        output = run_ruby(script, library: "mila/core_extension/all")

        assert_equal %([1]XY{"a" => {"b" => 1}}a\n1\n[1]Pathname0), output
      end

      def test_keepa_patches_datetime
        script = "print DateTime.at_keepa_minute(0).to_keepa_minute"
        output = run_ruby(script, library: "mila/core_extension/keepa")

        assert_equal "0", output
      end

      def test_pathname_patches_pathname_instances
        script = 'print Pathname("lib").to_pathname.is_a?(Pathname)'
        output = run_ruby(script, library: "mila/core_extension/pathname")

        assert_equal "true", output
      end

      def test_requiring_mila_patches_nothing
        output = run_ruby("Mila::LOADER.eager_load; print [].respond_to?(:pluck)", library: "mila")

        assert_equal "false", output
      end

      def test_loads_its_own_mila_over_another_on_the_load_path
        begin
          decoy = Pathname(Dir.mktmpdir)
          (decoy / "mila.rb").write("")
          command = [RbConfig.ruby, "-I", decoy.to_s, "-I", Testing.configuration.lib_dir.to_s]
          script = "print [{ a: 1 }].each.pluck(:a).inspect"
          output = Shell.capture(*command, "-r", "mila/core_extension/enumerable", "-e", script)

          assert_equal "[1]", output
        ensure
          FileUtils.rm_rf(decoy)
        end
      end
    end
  end
end
