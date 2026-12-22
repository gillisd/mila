module Support
  module Rescue
    def error_from
      begin
        yield
        nil
      rescue StandardError => e
        e
      end
    end
  end
end
