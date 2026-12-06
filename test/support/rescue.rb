module Support
  module Rescue
    def error_from
      yield
      nil
    rescue StandardError => e
      e
    end
  end
end
