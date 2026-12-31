# frozen_string_literal: true

require_relative "lib/pg_schema_casts/version"

Gem::Specification.new do |spec|
  spec.name = "pg_schema_casts"
  spec.version = PgSchemaCasts::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Keep PostgreSQL schema dumps stable across migrate and schema load"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/pg_schema_casts"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/pg_schema_casts/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 8.1"
  spec.add_dependency "pg", "~> 1.1"
end
