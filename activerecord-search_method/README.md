# SearchMethod

Declare pg_search scopes that list the fields they search.

`search_method` declares a [pg_search](https://github.com/Casecommons/pg_search)
full-text scope with prefix matching and `!term` negation turned on, and
names the fields it searches, so a search box can say what it looks at.
PostgreSQL only, as pg_search is.

## Usage

Loading the gem gives every ActiveRecord model the `search_method` macro;
outside Rails, `require "activerecord/search_method"`.

```ruby
class Person < ApplicationRecord
  belongs_to :team

  search_method against: %i[first_name last_name email],
    associated_against: {team: %i[name key]},
    order_within_rank: "people.last_name ASC"
end

Person.search("smi !ted")    # prefix match, leaving out Ted
Person.search_placeholder    # => "First, Last, Email, Team Name/Key"
Person.search_fields         # => ["First", "Last", "Email", "Team Name/Key"]
person.search_fields         # the same, from a record
```

The first argument names the scope and defaults to `:search`. Each name gets
its own `<name>_placeholder` and `<name>_fields`, so a model can declare
several:

```ruby
search_method :admin_search, against: %i[email], using: :trigram

Person.admin_search_placeholder   # => "Email"
Person.admin_search_fields        # => ["Email"]
```

A field name drops a trailing `_name` and is titleized, and an association's
fields are joined with `/` after the association name.

`opts:` lists the tsearch options to turn on, `%i[prefix negation]` unless
given; `opts: []` searches whole words only. `using:` replaces it with
pg_search's own `using`, and every other option, such as
`order_within_rank:` or `ranked_by:`, goes to `pg_search_scope` as it is.

## Installation

```ruby
gem "activerecord-search_method"
```

## Development

The specs need a PostgreSQL server with the `pg_trgm` extension available,
such as the official `postgres` Docker image. They read the connection from
libpq's `PGHOST`, `PGPORT`, `PGUSER` and `PGPASSWORD`, and create and drop an
`activerecord_search_method_test` database:

```sh
PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres bundle exec rake
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-search_method`. It builds the changelog from the changelog
trailers on commits under `activerecord-search_method/`, tags
`activerecord-search_method-v<version>`, and publishes the gem to
rubygems.org.
