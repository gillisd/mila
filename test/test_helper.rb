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

module Support
  module_function

  def test_dir
    Pathname(__dir__.to_s).expand_path
  end

  def support_dir
    test_dir / "support"
  end

  def fixture_dir
    support_dir / "fixtures"
  end

  def root_dir
    test_dir.parent
  end

  def lib_dir
    root_dir / "lib"
  end

  def lib_entrypoint
    lib_dir.join("mila").to_s
  end
end

require_relative Support.lib_entrypoint

Zeitwerk::Loader.new.tap do
  it.push_dir Support.support_dir, namespace: Support
  it.ignore("**/*_test.rb")
  it.collapse(Support.lib_dir / "mila/concerns/**/*")
  it.setup
end