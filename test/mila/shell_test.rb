require_relative "../test_helper"

module Mila
  class ShellTest < ::Minitest::Test
    include Support::Rescue

    class Terminal
      include Shell
    end

    def test_self_capture
      assert_equal "hello\n", Shell.capture("echo", "hello")
    end

    def test_self_capture_converts_arguments
      assert_equal "1 two\n", Shell.capture(:echo, 1, :two)
    end

    def test_self_capture_passes_stdin_data
      assert_equal "piped", Shell.capture("cat", stdin_data: "piped")
    end

    def test_self_capture_includes_stderr
      assert_equal "oops\n", Shell.capture("sh", "-c", "echo oops >&2")
    end

    def test_self_capture_does_not_use_a_shell
      assert_equal "$HOME\n", Shell.capture("echo", "$HOME")
    end

    def test_self_capture_raises_on_failure
      assert_raises(Shell::ShellExitError) { Shell.capture("sh", "-c", "exit 3") }
    end

    def test_shell_exit_error_is_a_mila_error
      assert_operator Shell::ShellExitError, :<, Mila::Error
    end

    def test_self_capture_raises_with_the_output
      error = error_from { Shell.capture("sh", "-c", "echo boom; exit 3") }

      assert_equal "boom\n", error.message
    end

    def test_self_capture_raises_with_the_command_when_there_is_no_output
      error = error_from { Shell.capture("sh", "-c", "exit 3") }

      assert_equal "sh -c exit 3 exited with status 3", error.message
    end

    def test_capture_is_private_when_included
      assert_includes Terminal.private_instance_methods, :capture
    end
  end
end
