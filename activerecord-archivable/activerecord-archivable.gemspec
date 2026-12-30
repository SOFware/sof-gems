# frozen_string_literal: true

require_relative "lib/activerecord/archivable/version"

Gem::Specification.new do |spec|
  spec.name = "activerecord-archivable"
  spec.version = Archivable::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Soft delete, restore and hard delete for ActiveRecord models"
  spec.homepage = "https://github.com/SOFware/activerecord-archivable"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "allowed_push_host" => "https://rubygems.pkg.github.com/sofware",
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 7.2"
  spec.add_dependency "activesupport", ">= 7.2"
  spec.add_dependency "permanent_records", ">= 6.0"
end
