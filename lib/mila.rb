require "zeitwerk"

##
# Top-level namespace for the mila gem.
module Mila
  LOADER = Zeitwerk::Loader.for_gem.tap(&:setup)

  ##
  # Base error class for mila.
  class Error < StandardError; end
end
