module Mila
  module Shell
    class ShellExitError < StandardError
    end

    module_function
    def capture(cmd, *args, stdin_data:)
      captured, status = Open3.capture2e(
        cmd.to_s,
        *args.map(&:to_s),
        stdin_data: stdin_data.to_s
      )

      unless status.success?
        raise ShellExitError, captured
      end

      captured
    end
  end
end