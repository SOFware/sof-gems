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
- partial index predicates, such as `t.index :status, where: "status IN ('draft')"`

Text inside string literals and quoted identifiers is left as it is. Expression
indexes and other parts of the schema are not touched.

It needs Active Record 8.1 or later and the `pg` adapter. Outside a Rails app,
`require "pg_schema_casts"` yourself.

## Installation

```ruby
gem "pg_schema_casts"
```

## Development

The specs need a PostgreSQL server to point at, such as the `postgres:17`
Docker image. They read the connection from libpq's `PGHOST`, `PGPORT`,
`PGUSER` and `PGPASSWORD`, and create and drop a `pg_schema_casts_test`
database:

```sh
PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres bundle exec rake
```

A CI job needs the same: a `postgres:17` service container with
`POSTGRES_PASSWORD` set, and the variables above pointing at it.

## Releasing

From this directory, `bundle exec rake release` builds the changelog from the
changelog trailers on commits under `pg_schema_casts/`, tags
`pg_schema_casts-v<version>`, and pushes the gem to rubygems.org.
