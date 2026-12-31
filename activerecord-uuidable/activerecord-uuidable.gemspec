# frozen_string_literal: true

require_relative "lib/activerecord/uuidable/version"

Gem::Specification.new do |spec|
  spec.name = "activerecord-uuidable"
  spec.version = Uuidable::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Assign and validate a UUID column on ActiveRecord models"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/activerecord-uuidable"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" =>
      "https://github.com/SOFware/sof-gems/blob/main/activerecord-uuidable/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 7.2"
  spec.add_dependency "activesupport", ">= 7.2"
end
