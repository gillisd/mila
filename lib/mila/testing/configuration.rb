module Mila
  module Testing
    # Configuration is what a project tells mila about its tests.
    #
    # ```
    # Mila::Testing.configure do |c|
    #   c.test_dir = "/project/test"
    #   c.framework = :rspec
    #   c.include_helper :fixture
    # end
    #
    # Mila::Testing.configuration.test_dir     # => #<Pathname:/project/test>
    # Mila::Testing.configuration.support_dir  # => #<Pathname:/project/test/support>
    # Mila::Testing.configuration.fixtures_dir # => #<Pathname:/project/test/support/fixtures>
    # Mila::Testing.configuration.project_dir  # => #<Pathname:/project>
    # Mila::Testing.configuration.lib_dir      # => #<Pathname:/project/lib>
    # Mila::Testing.configuration.framework    # => :rspec
    # ```
    #
    class Configuration
      # What `include` is sent to, for each test framework.
      #
      # ```
      # Mila::Testing::Configuration::FRAMEWORKS[:minitest].call # => Minitest::Test
      # Mila::Testing::Configuration::FRAMEWORKS[:rspec].call    # => RSpec.configuration
      # ```
      FRAMEWORKS = {
        minitest: -> { ::Minitest::Test },
        rspec: -> { ::RSpec.configuration },
      }.freeze

      # The modules that `include_helper` knows by name.
      #
      # ```
      # Mila::Testing::Configuration::HELPERS # => {fixture: Mila::Testing::Fixture, subject: Mila::Testing::Subject}
      # ```
      HELPERS = { fixture: Fixture, subject: Subject }.freeze

      # Returns the test framework of the project.
      #
      # ```
      # Mila::Testing::Configuration.new.framework # => :minitest
      # ```
      attr_reader :framework

      # Returns a configuration for Minitest with no directories and no helpers.
      #
      # ```
      # configuration = Mila::Testing::Configuration.new
      # configuration.framework # => :minitest
      # configuration.test_dir  # => raises Mila::Error
      # ```
      def initialize
        @framework = :minitest
        @helpers = []
        @applied = []
      end

      # Returns the directory that holds the tests.
      #
      # ```
      # configuration.test_dir = "test"
      # configuration.test_dir          # => #<Pathname:/project/test>
      # configuration.test_dir / "data" # => #<Pathname:/project/test/data>
      #
      # Mila::Testing::Configuration.new.test_dir # => raises Mila::Error: test_dir is not configured
      # ```
      def test_dir
        @test_dir || raise(Error, "test_dir is not configured")
      end

      # Sets the directory that holds the tests.
      #
      # ```
      # configuration.test_dir = __dir__
      # configuration.test_dir # => #<Pathname:/project/test>
      # ```
      def test_dir=(dir)
        refuse_change_of(:test_dir)
        @test_dir = expand_path(dir, setting: :test_dir)
      end

      # Returns the directory that holds the test support files.
      #
      # ```
      # configuration.test_dir = "/project/test"
      # configuration.support_dir # => #<Pathname:/project/test/support>
      # ```
      def support_dir
        test_dir / "support"
      end

      # Returns the directory of the project, which holds the tests.
      #
      # ```
      # configuration.test_dir = "/project/test"
      # configuration.project_dir # => #<Pathname:/project>
      # ```
      def project_dir
        test_dir.parent
      end

      # Returns the directory that holds the code of the project.
      #
      # ```
      # configuration.test_dir = "/project/test"
      # configuration.lib_dir                  # => #<Pathname:/project/lib>
      # configuration.lib_dir.join("order.rb") # => #<Pathname:/project/lib/order.rb>
      # ```
      def lib_dir
        project_dir / "lib"
      end

      # Returns the directory that holds the fixtures.
      #
      # ```
      # configuration.test_dir = "/project/test"
      # configuration.fixtures_dir # => #<Pathname:/project/test/support/fixtures>
      #
      # configuration.fixtures_dir = configuration.test_dir / "data"
      # configuration.fixtures_dir # => #<Pathname:/project/test/data>
      # ```
      def fixtures_dir
        @fixtures_dir || (support_dir / "fixtures")
      end

      # Sets the directory that holds the fixtures.
      #
      # ```
      # configuration.fixtures_dir = "spec/data"
      # configuration.fixtures_dir # => #<Pathname:/project/spec/data>
      #
      # configuration.test_dir = "test"
      # configuration.include_helper :fixture
      # configuration.apply
      # configuration.fixtures_dir = "elsewhere"
      # # => raises Mila::Error, "fixtures_dir cannot change once Mila::Testing has applied its helpers"
      # ```
      def fixtures_dir=(dir)
        refuse_change_of(:fixtures_dir)
        @fixtures_dir = expand_path(dir, setting: :fixtures_dir)
      end

      # Sets the test framework of the project.
      #
      # ```
      # configuration.framework = :rspec
      # configuration.framework = :cucumber # => raises ArgumentError: Unknown framework: :cucumber
      #
      # configuration.include_helper :subject
      # configuration.framework = :rspec # => raises ArgumentError: subject is a Minitest helper
      # ```
      def framework=(name)
        raise ArgumentError, "Unknown framework: #{name.inspect}" unless FRAMEWORKS.key?(name)

        refuse_change_of(:framework)

        reject_subject_under(name) if @helpers.include?(Subject)
        @framework = name
      end

      # Names a helper to include in every test. Subject is for Minitest only: RSpec has its own `subject`.
      #
      # ```
      # configuration.include_helper :fixture
      # configuration.include_helper :fixture # => ignored, already given
      # configuration.include_helper :factories # => raises ArgumentError: Unknown helper: :factories
      #
      # configuration.framework = :rspec
      # configuration.include_helper :subject # => raises ArgumentError: subject is a Minitest helper
      # ```
      def include_helper(name)
        helper = HELPERS.fetch(name) { raise ArgumentError, "Unknown helper: #{name.inspect}" }
        reject_subject_under(framework) if helper == Subject
        @helpers |= [helper]
      end

      # Includes the named helpers in every test of the framework, each helper once however often it is applied.
      #
      # ```
      # configuration.test_dir = "test"
      # configuration.include_helper :fixture
      # configuration.apply
      #
      # configuration.apply # => includes nothing again
      #
      # Minitest::Test.include?(Mila::Testing::Fixture) # => true
      # ```
      def apply
        pending = @helpers - @applied
        pending.each { tests.include it }
        @applied += pending
      end

      private

      def expand_path(dir, setting:)
        raise ArgumentError, "#{setting} must be a path, not #{dir.inspect}" unless dir in String | Pathname

        Pathname(dir).expand_path
      end

      def refuse_change_of(setting)
        return if @applied.empty?

        raise Error, "#{setting} cannot change once Mila::Testing has applied its helpers"
      end

      def reject_subject_under(name)
        raise ArgumentError, "subject is a Minitest helper" if name == :rspec
      end

      def tests
        begin
          FRAMEWORKS.fetch(framework).call
        rescue NameError
          raise Error, "#{framework} is not loaded; require it before configuring Mila::Testing"
        end
      end
    end
  end
end
