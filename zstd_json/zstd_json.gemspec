# frozen_string_literal: true

require_relative "lib/zstd_json/version"

Gem::Specification.new do |spec|
  spec.name = "zstd_json"
  spec.version = ZstdJson::VERSION
  spec.authors = ["Savannah Albanez"]
  spec.email = ["savannah.albanez@sofwarellc.com"]

  spec.summary = "Zstandard-compressed JSON requests and responses for Rails"
  spec.homepage = "https://github.com/SOFware/sof-gems/tree/main/zstd_json"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.4"

  spec.metadata = {
    "source_code_uri" => spec.homepage,
    "changelog_uri" => "https://github.com/SOFware/sof-gems/blob/main/zstd_json/CHANGELOG.md"
  }

  spec.files = Dir.chdir(__dir__) do
    Dir["lib/**/*", "config/**/*", "README.md", "CHANGELOG.md", "LICENSE.txt"]
  end
  spec.require_paths = ["lib"]

  spec.add_dependency "actionpack", ">= 7.1"
  spec.add_dependency "railties", ">= 7.1"
  spec.add_dependency "zstd-ruby", ">= 1.5", "< 3"
end
