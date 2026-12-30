# frozen_string_literal: true

require "yaml"

module Monorepo
  ROOT = File.expand_path("..", __dir__)
  TEST_DEFAULTS = {
    "ruby" => ["3.4", "4.0"],
    "test" => "bundle exec rake",
    "env" => {},
    "lint" => true
  }.freeze
  RELEASE_DEFAULTS = {"ruby" => "", "checksum" => false}.freeze

  def self.gems
    Dir[File.join(ROOT, "*/*.gemspec")].filter_map { |path|
      dir = File.basename(File.dirname(path))
      dir if File.basename(path, ".gemspec") == dir
    }.sort
  end

  def self.settings(gem)
    (YAML.safe_load_file(File.join(ROOT, "gems.yml")) || {}).fetch(gem, {})
  end
end
