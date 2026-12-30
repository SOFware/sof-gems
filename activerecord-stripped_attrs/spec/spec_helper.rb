# frozen_string_literal: true

if ENV["CI"]
  require "simplecov"
  SimpleCov.start { enable_coverage :branch }
end

require "active_record"
require "activerecord/stripped_attrs"
require "activerecord/stripped_attrs/rspec"

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Migration.verbose = false
ActiveRecord::Schema.define do
  create_table :notes do |t|
    t.string :title
    t.string :body
    t.string :tag
    t.string :type
    t.integer :rank
  end
end

class Note < ActiveRecord::Base
  stripped_attrs %i[title body]
  stripped_attrs :rank
end

class Memo < Note
  stripped_attrs :tag

  def tag=(value)
    super(value&.downcase)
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
