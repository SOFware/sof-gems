# frozen_string_literal: true

require_relative "lib/unpersisted_associations/version"

Gem::Specification.new do |spec|
  spec.name = "unpersisted_associations"
  spec.version = UnpersistedAssociations::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Let has_one readers answer on unsaved records"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/unpersisted_associations"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" =>
      "https://github.com/SOFware/sof-gems/blob/main/unpersisted_associations/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "activerecord", ">= 8.1"
end
