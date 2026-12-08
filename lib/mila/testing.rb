module Mila
  # Testing holds what helps a project test itself.
  #
  # ```
  # # test/test_helper.rb
  # Mila::Testing.configure do |c|
  #   c.root_dir = __dir__
  #   c.include_helper :fixtures
  # end
  #
  # class ImportTest < Minitest::Test
  #   def test_import
  #     assert_equal 20, load_fixture("order.json")[:total]
  #   end
  # end
  # ```
  #
  module Testing
    # Returns the Configuration of the project.
    #
    # ```
    # Mila::Testing.configuration.framework # => :minitest
    # ```
    def self.configuration
      @configuration ||= Configuration.new
    end

    # Yields the Configuration, then includes the helpers it names in every test of its framework.
    #
    # ```
    # Mila::Testing.configure do |c|
    #   c.root_dir = __dir__
    #   c.fixtures_dir = c.root_dir / "data"
    #   c.framework = :minitest
    #   c.include_helper :fixtures
    # end
    #
    # Mila::Testing.configuration.fixtures_dir         # => #<Pathname:/project/test/data>
    # Minitest::Test.include?(Mila::Testing::Fixtures) # => true
    # ```
    def self.configure
      yield configuration
      configuration.tap(&:apply)
    end
  end
end
