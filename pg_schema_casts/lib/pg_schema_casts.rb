# frozen_string_literal: true

require "active_support/lazy_load_hooks"
require_relative "pg_schema_casts/version"
require_relative "pg_schema_casts/schema_dumper"

ActiveSupport.on_load(:active_record_postgresqladapter) do
  ActiveRecord::ConnectionAdapters::PostgreSQL::SchemaDumper.prepend(PgSchemaCasts::SchemaDumper)
end
