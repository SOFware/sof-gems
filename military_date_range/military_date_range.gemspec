# frozen_string_literal: true

require_relative "lib/military_date_range/version"

Gem::Specification.new do |spec|
  spec.name = "military_date_range"
  spec.version = MilitaryDateRange::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Compact military-style formatting for date and time ranges"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/military_date_range"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/#{spec.name}/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]
end
