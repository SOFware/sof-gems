# frozen_string_literal: true

require_relative "lib/danger_sof/version"

Gem::Specification.new do |spec|
  spec.name = "danger-sof"
  spec.version = DangerSof::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Shared Danger checks for SOFware apps"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/danger-sof"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/danger-sof/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "danger-plugin-api", "~> 1.0"
end
