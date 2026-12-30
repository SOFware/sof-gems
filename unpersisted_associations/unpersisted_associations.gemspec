# frozen_string_literal: true

require_relative "lib/unpersisted_associations/version"

Gem::Specification.new do |spec|
  spec.name = "unpersisted_associations"
  spec.version = UnpersistedAssociations::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Let has_one readers answer on unsaved records"
  spec.homepage = "https://github.com/SOFware/unpersisted_associations"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "allowed_push_host" => "https://rubygems.pkg.github.com/sofware",
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 8.1"
end
