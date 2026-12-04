require "zeitwerk"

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
autoload :Shellwords, "shellwords"
autoload :URI, "uri"
autoload :Flexor, "flexor"
autoload :DateTime, "date"
autoload :Tempfile, "tempfile"
autoload :CSV, "csv"

##
# Top-level namespace for the mila gem.
module Mila
  LOADER = Zeitwerk::Loader.for_gem(warn_on_extra_files: false).tap do
    it.inflector.tap do
      it.inflect "json" => "JSON"
      it.inflect "http" => "HTTP"
      it.inflect "html" => "HTML"
      it.inflect "tcp" => "TCP"
      it.inflect "js" => "JS"
      it.inflect "json_methods" => "JSONMethods"
      it.inflect "datetime_methods" => "DateTimeMethods"
      it.inflect "csv" => "CSV"
    end
    it.collapse "**/concerns"
    it.setup
  end

  def self.root
    Pathname(__dir__.to_s).parent
  end

  ##
  # Base error class for mila.
  class Error < StandardError; end
end
