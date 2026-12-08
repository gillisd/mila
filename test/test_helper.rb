ENV["MT_NO_PLUGINS"] = "1" unless ENV["RM_INFO"]

require "bundler/setup"
require "minitest/autorun"
require "minitest/mock"
require "zeitwerk"

autoload :Forwardable, "forwardable"
autoload :SimpleDelegator, "delegate"
autoload :DelegateClass, "delegate"
autoload :Digest, "digest"
autoload :SecureRandom, "securerandom"
autoload :FileUtils, "fileutils"

unless ENV["RM_INFO"]
  require "minitest/reporters"
  Minitest::Reporters.use! [Minitest::Reporters::DefaultReporter.new(color: true)]
end

require_relative "../lib/mila"

Mila::Testing.configure do
  it.root_dir = __dir__
  it.include_helper :fixtures
end

module Support
end

Zeitwerk::Loader.new.tap do
  it.push_dir Mila::Testing.configuration.support_dir, namespace: Support
  it.ignore("**/*_test.rb")
  it.collapse(Mila::Testing.configuration.lib_dir / "mila/concerns/**/*")
  it.setup
end
