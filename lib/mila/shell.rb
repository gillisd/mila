module Mila
  ##
  # Runs commands without involving a shell.
  module Shell
    ##
    # Raised with the output of a command that exited unsuccessfully.
    class ShellExitError < StandardError
    end

    module_function

    ##
    # Runs +cmd+ with +args+ and returns its combined stdout and stderr.
    def capture(cmd, *args, stdin_data: "")
      captured, status = Open3.capture2e(
        cmd.to_s,
        *args.map(&:to_s),
        stdin_data: stdin_data.to_s,
      )

      raise ShellExitError, captured unless status.success?

      captured
    end
  end
end
