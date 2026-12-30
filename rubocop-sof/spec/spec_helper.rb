# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "rubocop/sof"
require "rubocop/rspec/support"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
