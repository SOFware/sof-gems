# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "activerecord/searchable_fields"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
