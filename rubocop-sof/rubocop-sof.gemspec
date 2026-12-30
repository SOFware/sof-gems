# frozen_string_literal: true

require_relative "lib/rubocop/sof/version"

Gem::Specification.new do |spec|
  spec.name = "rubocop-sof"
  spec.version = RuboCop::SOF::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "RuboCop cops shared across SOFware apps"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/rubocop-sof"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/rubocop-sof/CHANGELOG.md",
    "default_lint_roller_plugin" => "RuboCop::SOF::Plugin"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "lint_roller", "~> 1.1"
  spec.add_dependency "rubocop", "~> 1.72"
end
