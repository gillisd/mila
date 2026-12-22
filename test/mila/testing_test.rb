require_relative "../test_helper"

module Mila
  class TestingTest < ::Minitest::Test
    def configuration
      @configuration ||= Testing::Configuration.new
    end

    def configure(&)
      Testing.stub(:configuration, configuration) { Testing.configure(&) }
    end

    def test_self_configuration
      assert_instance_of Testing::Configuration, Testing.configuration
    end

    def test_self_configuration_is_memoized
      assert_same Testing.configuration, Testing.configuration
    end

    def test_self_configure_yields_the_configuration
      configure { it.test_dir = "/project/test" }
      expected_dir = Pathname("/project/test")

      assert_equal expected_dir, configuration.test_dir
    end

    def test_self_configure_returns_the_configuration
      assert_same(configuration, configure { it.test_dir = "/project/test" })
    end

    def test_self_configure_gives_every_test_the_fixtures
      text = load_fixture("note.txt")

      assert_equal "plain text\n", text
    end

    def test_self_configure_for_rspec
      script = <<~RUBY
        require "rspec/core"
        Mila::Testing.configure do |c|
          c.test_dir = "/project/spec"
          c.framework = :rspec
          c.include_helper :fixture
        end
        print RSpec.describe("order").new.fixtures_dir
      RUBY

      output = Shell.capture(RbConfig.ruby, "-I", Testing.configuration.lib_dir, "-r", "mila", "-e", script)

      assert_equal "/project/spec/support/fixtures", output
    end
  end
end
