# PgSchemaCasts

Keep PostgreSQL schema dumps stable across migrate and schema load.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "pg_schema_casts"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
