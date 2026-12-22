ENV["MT_NO_PLUGINS"] = "1" unless ENV["RM_INFO"]

require "bundler/setup"
require "minitest/autorun"
require "minitest/mock"
require "timeout"
require "zeitwerk"

autoload :Forwardable, "forwardable"
autoload :SimpleDelegator, "delegate"
autoload :DelegateClass, "delegate"
autoload :Digest, "digest"
autoload :SecureRandom, "securerandom"
autoload :FileUtils, "fileutils"

unless ENV["RM_INFO"]
  require "minitest/reporters"
  reporter = Minitest::Reporters::DefaultReporter.new(color: true)
  Minitest::Reporters.use! [reporter]
end

require_relative "../lib/mila"

Mila::Testing.configure do
  it.test_dir = __dir__
  it.include_helper :fixture
end

module Support
end

Zeitwerk::Loader.new.tap do
  it.push_dir Mila::Testing.configuration.support_dir, namespace: Support
  it.ignore("**/*_test.rb")
  it.setup
end

Warning.extend Support::CsvGemWarning
