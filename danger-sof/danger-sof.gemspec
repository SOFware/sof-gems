# frozen_string_literal: true

require_relative "lib/danger_sof/version"

Gem::Specification.new do |spec|
  spec.name = "danger-sof"
  spec.version = DangerSof::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Shared Danger checks for SOFware apps"
  spec.homepage = "https://github.com/SOFware/danger-sof"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "allowed_push_host" => "https://rubygems.pkg.github.com/sofware",
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "danger-plugin-api", "~> 1.0"
end
