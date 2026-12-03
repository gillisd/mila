require "test_helper"

class ZeitwerkTest < Minitest::Test
  def test_eager_loading
    Mila::LOADER.eager_load(force: true)

    assert_kind_of Zeitwerk::Loader, Mila::LOADER
  end
end
