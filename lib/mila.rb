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
autoload :Zlib, "zlib"

##
# Top-level namespace for the mila gem.
module Mila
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

  LOADER = Zeitwerk::Loader.for_gem(warn_on_extra_files: false).tap do
    it.inflector.inflect INFLECTIONS
    it.collapse "**/concerns"
    it.do_not_eager_load "#{__dir__}/mila/csv/setup.rb"
    it.setup
  end

  ##
  # The directory the gem is installed in.
  def self.root
    Pathname(__dir__.to_s).parent
  end

  ##
  # Base error class for mila.
  class Error < StandardError; end
end
