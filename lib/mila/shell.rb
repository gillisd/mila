require "open3"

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
    # Raised when a command cannot be run or does not exit successfully.
    #
    # ```
    # begin
    #   Mila::Shell.capture("sh", "-c", "echo boom >&2; exit 3")
    # rescue Mila::Shell::CommandError => e
    #   e.message           # => "sh -c echo boom >&2; exit 3 exited with status 3: boom"
    #   e.command           # => "sh -c echo boom >&2; exit 3"
    #   e.status.exitstatus # => 3
    #   e.stdout            # => ""
    #   e.stderr            # => "boom\n"
    # end
    #
    # begin
    #   Mila::Shell.capture("sh", "-c", "echo limit reached; exit 1")
    # rescue Mila::Shell::CommandError => e
    #   e.message # => "sh -c echo limit reached; exit 1 exited with status 1"
    #   e.stdout  # => "limit reached\n"
    # end
    #
    # begin
    #   Mila::Shell.capture("no-such-command")
    # rescue Mila::Shell::CommandError => e
    #   e.message # => "no-such-command could not be run: No such file or directory - no-such-command"
    #   e.status  # => nil
    #   e.stdout  # => nil
    # end
    # ```
    #
    class CommandError < Error
      attr_reader :command, :status, :stdout, :stderr

      def self.from_status(status, command:, stderr:, stdout:)
        detail = stderr.strip
        message = "#{command} #{describe(status)}"
        message += ": #{detail}" unless detail.empty?
        new(message, command:, status:, stdout:, stderr:)
      end

      def self.describe(status)
        return "was killed by signal #{status.termsig}" if status.signaled?

        "exited with status #{status.exitstatus}"
      end
      private_class_method :describe

      def self.from_spawn(error, command:)
        new("#{command} could not be run: #{error.message}", command:)
      end

      def initialize(message = nil, command: nil, status: nil, stdout: nil, stderr: nil)
        super(message)
        @command = command
        @status = status
        @stdout = stdout
        @stderr = stderr
      end
    end

    module_function

    # Runs `cmd` with `args` and returns what it wrote to stdout. Stderr is left out of the result
    # and goes into the message of the CommandError raised when the command fails; that error's
    # `stdout` holds what the command wrote to stdout.
    #
    # ```
    # Mila::Shell.capture("echo", "hello")                         # => "hello\n"
    # Mila::Shell.capture(:printf, "%s-%s", 1, 2)                  # => "1-2"
    # Mila::Shell.capture("sh", "-c", "echo out; echo err >&2")    # => "out\n"
    # Mila::Shell.capture("tr", "a-z", "A-Z", stdin_data: "hello") # => "HELLO"
    # Mila::Shell.capture("false")                                 # => raises Mila::Shell::CommandError
    # ```
    def capture(cmd, *args, stdin_data: "")
      raise ArgumentError, "capture needs a command" if cmd.to_s.empty?

      command = [cmd, *args].join(" ")
      stdout, stderr, status = Open3.capture3(cmd.to_s, *args.map(&:to_s), stdin_data: stdin_data.to_s)

      return stdout if status.success?

      raise CommandError.from_status(status, command:, stderr:, stdout:)
    rescue SystemCallError => e
      raise CommandError.from_spawn(e, command:)
    end
  end
end
