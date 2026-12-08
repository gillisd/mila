module Mila
  # Shell runs commands and returns their output.
  #
  # ```
  # Mila::Shell.capture("echo", "hello") # => "hello\n"
  #
  # class Repository
  #   include Mila::Shell
  #
  #   def head
  #     capture("git", "rev-parse", "--short", "HEAD")
  #   end
  # end
  #
  # Repository.new.head # => "4e0fb18\n"
  # ```
  #
  module Shell
    # Raised when a command exits unsuccessfully.
    #
    # ```
    # begin
    #   Mila::Shell.capture("ls", "/nonexistent")
    # rescue Mila::Shell::ShellExitError => e
    #   e.message # => "ls: cannot access '/nonexistent': No such file or directory\n"
    # end
    #
    # begin
    #   Mila::Shell.capture("false")
    # rescue Mila::Shell::ShellExitError => e
    #   e.message # => "false exited with status 1"
    # end
    # ```
    #
    class ShellExitError < Error
    end

    module_function

    # Runs `cmd` with `args` and returns what it wrote to stdout and stderr.
    #
    # ```
    # Mila::Shell.capture("echo", "hello")                         # => "hello\n"
    # Mila::Shell.capture(:printf, "%s-%s", 1, 2)                  # => "1-2"
    # Mila::Shell.capture("sh", "-c", "echo out; echo err >&2")    # => "out\nerr\n"
    # Mila::Shell.capture("tr", "a-z", "A-Z", stdin_data: "hello") # => "HELLO"
    # Mila::Shell.capture("ls", "/nonexistent")                    # => raises Mila::Shell::ShellExitError
    # ```
    def capture(cmd, *args, stdin_data: "")
      captured, status = Open3.capture2e(
        cmd.to_s,
        *args.map(&:to_s),
        stdin_data: stdin_data.to_s,
      )

      return captured if status.success?

      raise ShellExitError, captured unless captured.empty?

      raise ShellExitError, "#{[cmd, *args].join(" ")} exited with status #{status.exitstatus}"
    end
  end
end
