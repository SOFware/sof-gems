# frozen_string_literal: true

require "tempfile"

RSpec.describe PgSchemaCasts do
  let(:connection) { ActiveRecord::Base.lease_connection }

  around do |example|
    connection.transaction(requires_new: true) do
      example.run
      raise ActiveRecord::Rollback
    end
  end

  def dump
    ActiveRecord::SchemaDumper.dump(ActiveRecord::Base.connection_pool, StringIO.new).string
  end

  def dump_after_loading(schema)
    Tempfile.create(["schema", ".rb"]) do |file|
      file.write(schema)
      file.flush
      ActiveRecord::Migration.suppress_messages { load file.path }
    end
    dump
  end

  it "dumps a check constraint's IN list on a string column as a schema load reads it back" do
    connection.create_table(:posts) do |t|
      t.string :status
      t.check_constraint "status IN ('draft', 'published')", name: "known_status"
    end

    migrated = dump

    expect(migrated).to include(
      "ARRAY['draft'::character varying::text, 'published'::character varying::text]"
    )
    expect(dump_after_loading(migrated)).to eq(migrated)
  end

  it "dumps a partial index's IN list on a string column as a schema load reads it back" do
    connection.create_table(:posts) do |t|
      t.string :status
      t.index :status, where: "status IN ('draft', 'published')"
    end

    migrated = dump

    expect(migrated).to include(
      "ARRAY[('draft'::character varying)::text, ('published'::character varying)::text]"
    )
    expect(dump_after_loading(migrated)).to eq(migrated)
  end

  it "dumps an index without a predicate unchanged" do
    connection.create_table(:posts) { |t| t.string :status, index: true }

    expect(dump).to include('t.index ["status"], name: "index_posts_on_status"' + "\n")
  end

  it "dumps IN lists whose values hold quotes and backslashes as a schema load reads them back" do
    titles = ["it's", "back\\slash"].map { |value| connection.quote(value) }.join(", ")
    predicate = "title IN (#{titles}) AND priority > 0"

    connection.create_table(:posts) do |t|
      t.string :title
      t.integer :priority
      t.check_constraint predicate, name: "known_title"
      t.index :title, where: predicate
    end

    migrated = dump

    expect(dump_after_loading(migrated)).to eq(migrated)
  end

  it "dumps an IN list holding NULL as a schema load reads it back" do
    predicate = "status IN ('draft', NULL)"

    connection.create_table(:posts) do |t|
      t.string :status
      t.check_constraint predicate, name: "known_status"
      t.index :status, where: predicate
    end

    migrated = dump

    expect(dump_after_loading(migrated)).to eq(migrated)
  end

  it "leaves a string literal that looks like a cast alone" do
    check_look_alike = "ARRAY['::character varying]::text[]"
    index_look_alike = "(ARRAY['::character varying])::text[]"

    connection.create_table(:posts) do |t|
      t.string :title
      t.check_constraint "title <> #{connection.quote(check_look_alike)}", name: "look_alike"
      t.index :title, where: "title <> #{connection.quote(index_look_alike)}"
    end

    expect(dump).to include(connection.quote(check_look_alike), connection.quote(index_look_alike))
  end

  it "leaves a quoted column name that looks like a cast alone" do
    check_look_alike = "ARRAY['unchanged'::character varying]::text[]"
    index_look_alike = "(ARRAY['unchanged'::character varying])::text[]"
    check = "#{connection.quote_column_name(check_look_alike)} IS NULL"
    predicate = "#{connection.quote_column_name(index_look_alike)} IS NULL"

    connection.create_table(:posts) do |t|
      t.string check_look_alike
      t.string index_look_alike
      t.check_constraint check, name: "quoted"
      t.index :id, where: predicate
    end

    expect(dump).to include(
      "t.check_constraint #{check.inspect}",
      "where: #{"(#{predicate})".inspect}"
    )
  end
end
