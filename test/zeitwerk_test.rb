require_relative "test_helper"

class ZeitwerkTest < Minitest::Test
  parallelize_me!

  def run_ruby(script, from: Dir.pwd)
    lib_dir = Mila::Testing.configuration.lib_dir
    Mila::Shell.capture(RbConfig.ruby, "-C", from, "-I", lib_dir, "-r", "mila", "-e", script)
  end

  def test_eager_loading
    output = run_ruby('Mila::LOADER.eager_load(force: true); print "loaded"')

    assert_equal "loaded", output
  end

  def test_eager_loading_prints_no_ruby_warnings
    script = "Mila::LOADER.eager_load(force: true)"
    lib_dir = Mila::Testing.configuration.lib_dir.to_s
    _, warnings, = Open3.capture3(RbConfig.ruby, "-w", "-I", lib_dir, "-r", "mila", "-e", script)

    assert_empty warnings
  end

  def test_loads_concerns_from_another_directory
    output = run_ruby("print Mila::Lockable", from: Dir.tmpdir)

    assert_equal "Mila::Lockable", output
  end
end
