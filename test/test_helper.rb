ENV["MT_NO_PLUGINS"] = "1" unless ENV["RM_INFO"]

require "bundler/setup"
require "minitest/autorun"
require "minitest/mock"
require "zeitwerk"

autoload :Forwardable, "forwardable"
autoload :SimpleDelegator, "delegate"
autoload :DelegateClass, "delegate"
autoload :Base64, "base64"
autoload :Digest, "digest"
autoload :SecureRandom, "securerandom"
autoload :FileUtils, "fileutils"
autoload :Rake, "rake"
autoload :Benchmark, "benchmark/ips"

unless ENV["RM_INFO"]
  require "minitest/reporters"
  Minitest::Reporters.use! [Minitest::Reporters::DefaultReporter.new(color: true)]
end

require_relative "../lib/mila.rb"

module Support
  include Mila::Testing::Support

  test_root_dir __dir__
end

Zeitwerk::Loader.new.tap do
  it.push_dir Support.support_dir, namespace: Support
  it.ignore("**/*_test.rb")
  it.collapse(Support.lib_dir / "mila/concerns/**/*")
  it.setup
end