require_relative "test_helper"

class MilaTest < Minitest::Test
  parallelize_me!

  def test_self_root
    gemspec_path = Mila.root.join("mila.gemspec")

    assert_path_exists gemspec_path
  end
end
