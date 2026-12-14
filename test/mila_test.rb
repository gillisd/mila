require_relative "test_helper"

class MilaTest < Minitest::Test
  parallelize_me!

  def test_self_root
    assert_path_exists Mila.root.join("mila.gemspec")
  end
end
