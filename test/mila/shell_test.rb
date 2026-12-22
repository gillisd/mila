require_relative "../test_helper"

module Mila
  class ShellTest < ::Minitest::Test
    parallelize_me!

    include Support::Rescue

    class Terminal
      include Shell
    end

    def test_self_capture
      output = Shell.capture("echo", "hello")

      assert_equal "hello\n", output
    end

    def test_self_capture_converts_arguments
      output = Shell.capture(:echo, 1, :two)

      assert_equal "1 two\n", output
    end

    def test_self_capture_passes_stdin_data
      output = Shell.capture("cat", stdin_data: "piped")

      assert_equal "piped", output
    end

    def test_self_capture_does_not_use_a_shell
      output = Shell.capture("echo", "$HOME")

      assert_equal "$HOME\n", output
    end

    def test_self_capture_leaves_out_stderr
      output = Shell.capture("sh", "-c", "echo warn >&2; echo ok")

      assert_equal "ok\n", output
    end

    def test_self_capture_names_the_command_and_its_stderr
      assert_equal "sh -c echo boom >&2; exit 3 exited with status 3: boom",
                   error_from { Shell.capture("sh", "-c", "echo boom >&2; exit 3") }.message
    end

    def test_self_capture_names_a_command_that_prints_nothing
      assert_equal "false exited with status 1", error_from { Shell.capture("false") }.message
    end

    def test_self_capture_names_the_signal_that_killed_the_command
      assert_equal "sh -c kill -9 $$ was killed by signal 9",
                   error_from { Shell.capture("sh", "-c", "kill -9 $$") }.message
    end

    def test_self_capture_raises_command_error_for_a_missing_command
      assert_kind_of(Shell::CommandError, error_from { Shell.capture("no-such-command-mila") })
    end

    def test_self_capture_names_a_missing_command
      assert_equal "no-such-command-mila could not be run: No such file or directory - no-such-command-mila",
                   error_from { Shell.capture("no-such-command-mila") }.message
    end

    def test_command_error_is_a_mila_error
      assert_operator Shell::CommandError, :<, Mila::Error
    end

    def test_command_error_carries_the_stdout_of_the_command
      assert_equal "limit reached\n", error_from { Shell.capture("sh", "-c", "echo limit reached; exit 1") }.stdout
    end

    def test_command_error_keeps_stdout_out_of_its_message
      assert_equal "sh -c echo limit reached; exit 1 exited with status 1",
                   error_from { Shell.capture("sh", "-c", "echo limit reached; exit 1") }.message
    end

    def test_command_error_of_a_missing_command_has_no_stdout
      assert_nil error_from { Shell.capture("no-such-command-mila") }.stdout
    end

    def test_command_error_carries_the_command
      assert_equal "sh -c exit 3", error_from { Shell.capture("sh", "-c", "exit 3") }.command
    end

    def test_command_error_carries_the_status
      assert_equal 3, error_from { Shell.capture("sh", "-c", "exit 3") }.status.exitstatus
    end

    def test_command_error_has_no_status_for_a_missing_command
      assert_nil error_from { Shell.capture("no-such-command-mila") }.status
    end

    def test_capture_is_private_when_included
      assert_includes Terminal.private_instance_methods, :capture
    end

    def test_self_capture_rejects_an_empty_command
      assert_equal "capture needs a command", error_from { Shell.capture("") }.message
    end

    def test_self_capture_keeps_the_stderr_of_a_failed_command
      assert_equal "boom\n", error_from { Shell.capture("sh", "-c", "echo boom >&2; exit 3") }.stderr
    end

    def test_self_capture_names_a_command_whose_stderr_is_not_utf8
      assert_kind_of(Shell::CommandError, error_from { Shell.capture("sh", "-c", "printf '\\377' >&2; exit 1") })
    end

    def test_including_shell_leaves_the_name_outcome_alone
      assert_raises(NameError) { Terminal.class_eval("Outcome", __FILE__, __LINE__) }
    end
  end
end
