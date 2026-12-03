
ENV["MT_NO_PLUGINS"] = "1" unless ENV["RM_INFO"]

require "bundler/setup"
require "zeitwerk"

autoload :Forwardable, 'forwardable'
autoload :SimpleDelegator, 'delegate'
autoload :DelegateClass, 'delegate'
autoload :Base64, 'base64'
autoload :Digest, 'digest'
autoload :SecureRandom, 'securerandom'
autoload :FileUtils, 'fileutils'
autoload :Rake, 'rake'
autoload :Benchmark, 'benchmark/ips'

require "minitest/autorun"

unless ENV["RM_INFO"]
  require "minitest/reporters"
  Minitest::Reporters.use! [Minitest::Reporters::DefaultReporter.new(color: true)]
end

module Support
end


test_dir = Pathname(__dir__.to_s)
support_dir = test_dir / "support"
root_dir = test_dir.parent
lib_dir = root_dir / "lib"
entrypoint = lib_dir.join("mila").to_s
require_relative entrypoint

Zeitwerk::Loader.new.tap do
  it.push_dir support_dir, namespace: Support
  it.ignore('**/*_test.rb')
  it.collapse('lib/mila/concerns/**/*')
  it.setup
end

