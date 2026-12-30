# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "active_record"
require "pg_schema_casts"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }

  database = "pg_schema_casts_test"
  connect_to = lambda do |name|
    ActiveRecord::Base.establish_connection(adapter: "postgresql", database: name)
  end

  config.before(:suite) do
    connect_to.call("postgres")
    ActiveRecord::Base.lease_connection.drop_database(database)
    ActiveRecord::Base.lease_connection.create_database(database)
    connect_to.call(database)
  end

  config.after(:suite) do
    connect_to.call("postgres")
    ActiveRecord::Base.lease_connection.drop_database(database)
  end
end
