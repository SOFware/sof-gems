# frozen_string_literal: true

require_relative "lib/aggregate_fields/version"

Gem::Specification.new do |spec|
  spec.name = "aggregate_fields"
  spec.version = AggregateFields::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Declare an aggregate's fields once and derive the rest from them"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/aggregate_fields"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" =>
      "https://github.com/SOFware/sof-gems/blob/main/aggregate_fields/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "activesupport", ">= 7.1"
  spec.add_dependency "dry-initializer", "~> 3.1"
  spec.add_dependency "dry-schema", ">= 1.14", "< 1.18"
end
