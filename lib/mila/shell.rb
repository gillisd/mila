module Mila
  # Shell runs commands and returns their output.
  #
  # ```
  # Mila::Shell.capture("echo", "hello") # => "hello\n"
  # ```
  #
  # Including it gives a class a private `capture`.
  #
  # ```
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
    # Raised when a command exits unsuccessfully. Its message is the output of the command.
    #
    # ```
    # begin
    #   Mila::Shell.capture("ls", "/nonexistent")
    # rescue Mila::Shell::ShellExitError => e
    #   e.message # => "ls: cannot access '/nonexistent': No such file or directory\n"
    # end
    # ```
    #
    class ShellExitError < StandardError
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

      raise ShellExitError, captured unless status.success?

      captured
    end
  end
end
