require "bundler/gem_tasks"

require "minitest/test_task"

Minitest::TestTask.create

require "rubocop/rake_task"
RuboCop::RakeTask.new

require "gempilot/version_task"
Gempilot::VersionTask.new

require "gempilot/zeitwerk_task"
Gempilot::ZeitwerkTask.new

require "gempilot/rbs_task"
Gempilot::RBSTask.new

task default: [:test, :rubocop, "rbs:validate", "rbs:library"]
