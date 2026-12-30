# PgSchemaCasts

Keep PostgreSQL schema dumps stable across migrate and schema load.

PostgreSQL rewrites `status IN ('draft', 'published')` on a string column into
an array cast, and it writes that cast differently depending on how the
constraint was created. A database built by migrations dumps

```
status::text = ANY (ARRAY['draft'::character varying, ...]::text[])
```

while one built by `db:schema:load` from that dump reads it back as

```
status::text = ANY (ARRAY['draft'::character varying::text, ...])
```

so `schema.rb` changes depending on which database dumped it. PgSchemaCasts makes
the schema dumper always write the second form, which loads back unchanged.

## Usage

Add the gem wherever the schema is dumped, usually development and test:

```ruby
group :development, :test do
  gem "pg_schema_casts"
end
```

There is nothing to call or configure. When Active Record loads its PostgreSQL
adapter, the gem patches the adapter's schema dumper, and `db:schema:dump`
(including the dump after `db:migrate`) writes the stable form for:

- check constraints, such as `t.check_constraint "status IN ('draft', 'published')"`
- partial index predicates, such as `t.index :status, where: "status IN ('draft', 'published')"`

Text inside string literals and quoted identifiers is left as it is. Index
expressions, exclusion constraints and the rest of the schema are not touched.

It needs Active Record 8.1 or later and the `pg` adapter. Outside a Rails app,
`require "pg_schema_casts"` yourself.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "pg_schema_casts"
end
```

## Development

The specs need a PostgreSQL server to point at, such as the `postgres:17`
Docker image. They read the connection from libpq's `PGHOST`, `PGPORT`,
`PGUSER` and `PGPASSWORD`, and create and drop a `pg_schema_casts_test`
database:

```sh
PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres bundle exec rake
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
