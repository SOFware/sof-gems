# frozen_string_literal: true

require_relative "lib/que/patches/version"

Gem::Specification.new do |spec|
  spec.name = "que-patches"
  spec.version = Que::Patches::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Stopgap fixes and opt-in tweaks for Que and que-view"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/que-patches"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/que-patches/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "que", "~> 2.4"
end
