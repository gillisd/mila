require "tmpdir"
require "yaml"

# DependentProject is a throwaway project that depends on mila, the way a gem user's project does, so mila's
# signatures load through its gemspec and sig/manifest.yaml alone.
#
# ```
# Dir.mktmpdir { DependentProject.new(it).validate_rbs }
# ```
#
class DependentProject
  include Rake::FileUtilsExt

  ROOT = Pathname(__dir__).parent

  def initialize(dir)
    @dir = Pathname(dir)
  end

  # Installs the project's gems and RBS collection, then validates every signature it loads, mila's included.
  def validate_rbs
    write_gemfile
    write_collection
    Bundler.with_unbundled_env do
      run "bundle", "install", "--quiet"
      run "bundle", "exec", "rbs", "collection", "install"
      run "bundle", "exec", "rbs", "validate"
    end
  end

  private

  def write_gemfile
    (@dir / "Gemfile").write(<<~GEMFILE)
      source "https://rubygems.org"
      gem "mila", path: #{ROOT.to_s.dump}
      gem "rbs"
    GEMFILE
  end

  def write_collection
    collection = YAML.load_file(ROOT / "rbs_collection.yaml").slice("sources", "path")
    collection["gems"] = [{ "name" => "rbs", "ignore" => true }]
    yaml = YAML.dump(collection)
    (@dir / "rbs_collection.yaml").write(yaml)
  end

  def run(*command)
    sh(*command, chdir: @dir)
  end
end

namespace :rbs do
  desc "Validate sig/ as a project that depends on mila loads it, through the gemspec and sig/manifest.yaml"
  task :library do
    Dir.mktmpdir { DependentProject.new(it).validate_rbs }
  end
end
