require_relative "../../test_helper"
require "rubygems/package"

class EnhancedRubygemsHookTest < Minitest::Test
  include Support::Fixtures

  class DownloadedFile < SimpleDelegator
    def initialize(pathlike, download_dir:)
      @download_dir = Pathname(download_dir)
      super(Pathname(pathlike))
    end

    def to_s
      relative_path.to_path
    end

    alias to_path to_s

    def root_dir
      @download_dir
    end

    def relative_path
      relative_path_from(@download_dir)
    end
  end

  class EnhancedPackage < SimpleDelegator
    def initialize(package)
      super
      @new_spec = spec.clone
    end

    def package
      __getobj__
    end

    def add_extra_rdoc_files
      needed_files = available_docs + downloaded_docs - spec_documentable_files
      @new_spec.extra_rdoc_files += needed_files.map(&:to_s)
      self.spec = @new_spec
    end

    def has_ancestor?(file, dir)
      file.ascend
          .to_a
          .include?(dir)
    end

    def download_dir
      @download_dir ||= Pathname(Dir.mktmpdir)
    end

    def spec_documentable_files
      spec_extra_rdoc_files + spec_source_files
    end

    def spec_extra_rdoc_files
      spec.extra_rdoc_files
          .map { Pathname.new(it) }
          .flatten
    end

    def spec_source_files
      source_paths = spec.source_paths
                         .map { Pathname(it) }
      spec.files
          .map { Pathname(it) }
          .select {
            it.ascend
              .to_a
              .then { it & source_paths }
              .any?
          }
          .flatten
    end

    def available_docs
      contents.map { Pathname.new(it) }
              .select { it.extname in /rdoc|md/i }
    end

    def downloaded_docs
      @downloaded_docs ||= begin
        find_unpackaged_docs
          .map { Pathname(it) }
          .select { has_ancestor?(it, download_dir) }
          .map { DownloadedFile.new(it, download_dir: download_dir) }
      end
    end

    def repo_path
      repo_from_homepage || repo_from_metadata
    end

    def find_unpackaged_docs
      grab_script_path = Mila.root / "bin/grab"
      raise NameError, "grab script not found at #{grab_script_path.to_path}" unless grab_script_path.exist?

      dir = download_dir

      globs = "**/*.rdoc **/*.md README Readme LICENSE CHANGELOG HISTORY"
      split_globs = Shellwords.shellsplit(globs)
      cmd = []
      cmd << grab_script_path.to_path.to_s
      cmd << "--output-dir"
      cmd << dir.to_s
      cmd << repo_path.to_s
      cmd += split_globs.map { "\"#{it}\"" } # Ensure proper quoting of paths
      puts "Running command: #{cmd.join(" ")}"
      system(*cmd)

      remote_docs = dir.glob(split_globs)
                       .map { it.relative_path_from(dir) }
      (remote_docs - available_docs)
        .map { dir.join it }
        .map(&:to_path)
    end

    private

    def repo_from_metadata
      spec.metadata
          .values
          .map { URI.parse(it) }
          .select { it.host == "github.com" }
          .select { it.path in %r{^/[^/]+/[^/]+$} }
          .map { parse_repo(it) }
          .first
          .to_s
    end

    def repo_from_homepage
      uri = URI.parse(spec.homepage)
      parse_repo(uri)
    end

    def parse_repo(uri)
      return nil unless uri.host == "github.com"

      uri.path
         .then { Pathname(it) }
         .then {
           it.dirname
             .basename
             .join(it.basename)
         }
    end
  end

  def test_install_rake
    Dir.mktmpdir do |dir|
      dir = Pathname(dir)
      with_fixture "rake-13.2.1.gem" do
        it.size
        package = Gem::Package.new(it.path)
        enhanced_package = EnhancedPackage.new(package)
        # assert_equal 8, enhanced_package.spec.extra_rdoc_files.count

        installer = Gem::Installer.new(
          enhanced_package,
          install_dir: dir.to_path,
        )
        installer.install
        install_dir = dir.join("gems/rake-13.2.1")
        assert_path_exists install_dir
        assert_path_exists install_dir.join("lib/rake.rb")

        doc_dir = dir.join("doc/rake-13.2.1")
        refute_path_exists doc_dir

        keys_to_unset = (ENV.to_h.keys - Bundler.unbundled_env.keys)
        command = keys_to_unset.each_with_object(StringIO.new) do |key, io|
          io.write "unset #{key}; "
        end
        command.write "export GEM_HOME=#{dir.to_path}; "
        command.write "export GEM_PATH=#{dir.to_path}; "
        command.write "gem install rdoc --no-document; "
        command.write "gem rdoc --ri --rdoc rake"
        FileUtils.chdir(dir) do
          system command.string
          assert_path_exists doc_dir

          puts doc_dir.join("ri").glob("**/*.ri").count
          puts doc_dir.join("rdoc").glob("**/*.html").count
          # assert_equal 295, doc_dir.join('ri').glob('**/*.ri').count
          # assert_equal 56, doc_dir.join('rdoc').glob('**/*.html').count
        end
      end
    end
  end

  def test_install_sequel
    Dir.mktmpdir do |dir|
      dir = Pathname(dir)
      with_fixture "sequel-5.90.0.gem" do
        it.size
        package = Gem::Package.new(it.path)
        enhanced_package = EnhancedPackage.new(package)
        enhanced_package.add_extra_rdoc_files
        assert_equal 34, enhanced_package.spec.extra_rdoc_files.count

        installer = Gem::Installer.new(
          enhanced_package,
          install_dir: dir.to_path,
        )
        installer.install

        install_dir = dir.join("gems/sequel-5.90.0")
        assert_path_exists install_dir
        assert_path_exists install_dir.join("lib/sequel.rb")

        enhanced_package.downloaded_docs
                        .each do
          target_path = install_dir.join(it.relative_path)
          FileUtils.mkdir_p target_path.dirname
          FileUtils.ln_s(it.expand_path, target_path)
        end

        doc_dir = dir.join("doc/sequal-5.90.0")
        refute_path_exists doc_dir

        keys_to_unset = (ENV.to_h.keys - Bundler.unbundled_env.keys)
        command = keys_to_unset.each_with_object(StringIO.new) do |key, io|
          io.write "unset #{key}; "
        end
        command.write "export GEM_HOME=#{dir.to_path}; "
        command.write "export GEM_PATH=#{dir.to_path}; "
        command.write "env; "
        command.write "gem install rdoc --no-document; "
        command.write "gem rdoc --ri --rdoc sequel"
        FileUtils.chdir(dir) do
          system command.string
          assert_path_exists doc_dir

          assert_equal 5790, doc_dir.join("ri").glob("**/*.ri").count
          assert_equal 777, doc_dir.join("rdoc").glob("**/*.html").count
          doc_dir
        end
      end
    end
  end

  def test_install_minitest
    Dir.mktmpdir do |dir|
      dir = Pathname(dir)
      with_fixture "minitest-5.25.4.gem" do
        it.size
        package = Gem::Package.new(it.path)
        enhanced_package = EnhancedPackage.new(package)
        enhanced_package.add_extra_rdoc_files
        assert_equal 3, enhanced_package.spec.extra_rdoc_files.count

        installer = Gem::Installer.new(
          enhanced_package,
          install_dir: dir.to_path,
        )
        installer.install

        install_dir = dir.join("gems/minitest-5.25.4")
        assert_path_exists install_dir
        assert_path_exists install_dir.join("lib/minitest.rb")

        enhanced_package.downloaded_docs
                        .each do
          target_path = install_dir.join(it.relative_path)
          FileUtils.mkdir_p target_path.dirname
          FileUtils.ln_s(it.expand_path, target_path)
        end

        doc_dir = dir.join("doc/minitest-5.25.4")
        refute_path_exists doc_dir

        keys_to_unset = (ENV.to_h.keys - Bundler.unbundled_env.keys)
        command = keys_to_unset.each_with_object(StringIO.new) do |key, io|
          io.write "unset #{key}; "
        end
        command.write "export GEM_HOME=#{dir.to_path}; "
        command.write "export GEM_PATH=#{dir.to_path}; "
        command.write "env; "
        command.write "gem install rdoc --no-document; "
        command.write "gem rdoc --ri --rdoc minitest"
        FileUtils.chdir(dir) do
          system command.string
          assert_path_exists doc_dir

          assert_equal 271, doc_dir.join("ri").glob("**/*.ri").count
          assert_equal 50, doc_dir.join("rdoc").glob("**/*.html").count
          doc_dir
        end
      end
    end
  end
end
