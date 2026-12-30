# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "active_record"
require "activerecord/search_method"

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!
  config.expect_with(:rspec) { |c| c.syntax = :expect }

  database = "activerecord_search_method_test"
  connect_to = lambda do |name|
    ActiveRecord::Base.establish_connection(adapter: "postgresql", database: name)
  end

  config.before(:suite) do
    connect_to.call("postgres")
    ActiveRecord::Base.lease_connection.drop_database(database)
    ActiveRecord::Base.lease_connection.create_database(database)
    connect_to.call(database)

    ActiveRecord::Migration.verbose = false
    ActiveRecord::Schema.define do
      enable_extension "pg_trgm"

      create_table :teams do |t|
        t.string :name
        t.string :key
      end

      create_table :people do |t|
        t.string :first_name
        t.string :last_name
        t.string :email
        t.references :team
      end
    end
  end

  config.after(:suite) do
    connect_to.call("postgres")
    ActiveRecord::Base.lease_connection.drop_database(database)
  end

  config.around do |example|
    ActiveRecord::Base.transaction do
      example.run
      raise ActiveRecord::Rollback
    end
  end
end
