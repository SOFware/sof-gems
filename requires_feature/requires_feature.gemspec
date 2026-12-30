# frozen_string_literal: true

require_relative "lib/requires_feature/version"

Gem::Specification.new do |spec|
  spec.name = "requires_feature"
  spec.version = RequiresFeature::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Gate Rails controller actions behind feature flags"
  spec.homepage = "https://github.com/SOFware/requires_feature"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "allowed_push_host" => "https://rubygems.pkg.github.com/sofware",
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "actionpack", ">= 7.1"
  spec.add_dependency "activesupport", ">= 7.1"
end
