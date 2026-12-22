module Support
  module CsvGemWarning
    REPEATED_NEWLINE = %r{/csv/writer\.rb:\d+: warning: character class has duplicated range}

    def warn(message, ...)
      super unless REPEATED_NEWLINE.match?(message)
    end
  end
end
