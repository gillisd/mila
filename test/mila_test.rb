require_relative "test_helper"

class MilaTest < Minitest::Test
  def test_that_it_has_a_version_number
    refute_nil Mila::VERSION
  end

  def test_self_root
    assert_path_exists Mila.root.join("mila.gemspec")
  end

  def test_error_is_a_standard_error
    assert_operator Mila::Error, :<, StandardError
  end
end
