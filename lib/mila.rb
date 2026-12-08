require "zeitwerk"

autoload :Benchmark, "benchmark"
autoload :Forwardable, "forwardable"
autoload :SimpleDelegator, "delegate"
autoload :DelegateClass, "delegate"
autoload :Digest, "digest"
autoload :SecureRandom, "securerandom"
autoload :FileUtils, "fileutils"
autoload :JSON, "json"
autoload :OpenSSL, "openssl"
autoload :Open3, "open3"
autoload :Pathname, "pathname"
autoload :StringScanner, "strscan"
autoload :StringIO, "stringio"
autoload :Shellwords, "shellwords"
autoload :URI, "uri"
autoload :Flexor, "flexor"
autoload :DateTime, "date"
autoload :Tempfile, "tempfile"
autoload :CSV, "csv"
autoload :MiniRacer, "mini_racer"
autoload :Zlib, "zlib"

# Mila is a grab bag of Ruby tools.
#
# ```
# require "mila"
#
# Mila::Shell.capture("echo", "hello") # => "hello\n"
# ```
#
module Mila
  # The file names that are loaded as acronyms.
  #
  # ```
  # Mila::INFLECTIONS["json"]         # => "JSON"
  # Mila::INFLECTIONS["json_methods"] # => "JSONMethods"
  # ```
  INFLECTIONS = {
    "json" => "JSON",
    "http" => "HTTP",
    "html" => "HTML",
    "tcp" => "TCP",
    "js" => "JS",
    "json_methods" => "JSONMethods",
    "datetime_methods" => "DateTimeMethods",
    "csv" => "CSV",
  }.freeze

  # The Zeitwerk loader that loads the classes and modules of mila when they are first used.
  #
  # ```
  # Mila::LOADER.tag        # => "mila"
  # Mila::LOADER.eager_load # => nil
  # ```
  LOADER = Zeitwerk::Loader.for_gem(warn_on_extra_files: false).tap do
    it.inflector.inflect INFLECTIONS
    it.collapse "#{__dir__}/mila/concerns"
    it.do_not_eager_load "#{__dir__}/mila/csv/setup.rb"
    it.setup
  end

  # Returns the directory the gem is installed in.
  #
  # ```
  # Mila.root                             # => #<Pathname:/path/to/mila>
  # Mila.root.join("lib/mila.rb").exist? # => true
  # ```
  def self.root
    Pathname(__dir__.to_s).parent
  end

  # The error class to inherit from for errors raised by mila.
  #
  # ```
  # class ImportError < Mila::Error; end
  #
  # begin
  #   raise ImportError, "no rows"
  # rescue Mila::Error => e
  #   e.message # => "no rows"
  # end
  #
  # Mila::Shell::ShellExitError.superclass       # => Mila::Error
  # Mila::Lockable::LockedWriterError.superclass # => Mila::Error
  # ```
  #
  class Error < StandardError; end
end
