require_relative "lib/mila/version"

Gem::Specification.new do
  it.name = "mila"
  it.version = Mila::VERSION
  it.authors = ["David Gillis"]
  it.email = ["david@flipmine.com"]
  it.summary = "libgrabbag"
  it.license = "MIT"
  it.required_ruby_version = ">= 4.0.10"

  gemspec_file = File.basename(__FILE__)
  files = IO.popen(["git", "ls-files", "-z"], chdir: __dir__, err: IO::NULL) {
    it.readlines("\x0", chomp: true).reject do
      (it == gemspec_file) ||
      it.start_with?("bin/", "test/", "spec/", "features/", ".git", "Gemfile")
    end
  }
  files = Dir.glob("{lib,exe}/**/*").push("README.md", "LICENSE.txt", "Rakefile") if files.empty?
  it.files = files
  it.bindir = "exe"
  executables = files.grep(%r{\Aexe/}) { File.basename(it) }
  it.executables = executables
  it.require_paths = ["lib"]

  it.add_dependency "benchmark", ">= 0.5"
  it.add_dependency "benchmark-ips", "~> 2.15"
  it.add_dependency "csv", "~> 3.3", ">= 3.3.8"
  it.add_dependency "flexor", "~> 0.1"
  it.add_dependency "zeitwerk"
  it.metadata["rubygems_mfa_required"] = "true"
end
