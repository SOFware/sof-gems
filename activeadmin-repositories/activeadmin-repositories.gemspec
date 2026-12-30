# frozen_string_literal: true

require_relative "lib/activeadmin/repositories/version"

Gem::Specification.new do |spec|
  spec.name = "activeadmin-repositories"
  spec.version = ActiveAdminRepositories::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Register repositories of plain-Ruby entities with ActiveAdmin"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/activeadmin-repositories"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" =>
      "https://github.com/SOFware/sof-gems/blob/main/activeadmin-repositories/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 7.2"
  spec.add_dependency "ransack", ">= 4.0"
end
