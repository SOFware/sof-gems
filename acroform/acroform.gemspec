# frozen_string_literal: true

require_relative "lib/acroform/version"

Gem::Specification.new do |spec|
  spec.name = "acroform"
  spec.version = Acroform::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Fill and inspect PDF forms (AcroForm) with HexaPDF"
  spec.homepage = "https://github.com/SOFware/acroform"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "allowed_push_host" => "https://rubygems.pkg.github.com/sofware",
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md"
  }

  spec.files = Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "hexapdf", "~> 1.11"
end
