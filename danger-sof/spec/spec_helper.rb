# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "danger"
require "danger_plugin"

module DangerfileHelpers
  def testing_env
    {
      "HAS_JOSH_K_SEAL_OF_APPROVAL" => "true",
      "TRAVIS_PULL_REQUEST" => "800",
      "TRAVIS_REPO_SLUG" => "SOFware/app",
      "TRAVIS_COMMIT_RANGE" => "759adcbd0d8f...13c4dc8bb61d",
      "DANGER_GITHUB_API_TOKEN" => "fake-token"
    }
  end

  def testing_dangerfile
    env = Danger::EnvironmentManager.new(testing_env)
    Danger::Dangerfile.new(env, Cork::Board.new(out: StringIO.new))
  end
end

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.include DangerfileHelpers
end
