# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "active_record"
require "unpersisted_associations"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:companies)
  create_table(:departments) { |t| t.references :company }
  create_table(:employees) { |t| t.references :department }
  create_table(:badges) { |t| t.references :employee }
  create_table(:photos) { |t| t.references :imageable, polymorphic: true }
end

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }
end
