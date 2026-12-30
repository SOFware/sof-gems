# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "active_record"
require "activerecord/filterable"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false
ActiveRecord::Schema.define do
  create_table :people do |t|
    t.string :name
    t.text :bio
    t.integer :age
    t.integer :role
    t.datetime :joined_at
  end
end

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }

  config.around do |example|
    ActiveRecord::Base.transaction do
      example.run
      raise ActiveRecord::Rollback
    end
  end
end
