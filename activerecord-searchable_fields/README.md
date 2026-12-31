# SearchableFields

A case-insensitive substring search scope over ActiveRecord columns.

`searchable_fields %i[name email]` gives a model a `search` scope that keeps
the rows where any of those columns contains the term, ignoring case. Each
column is compared as text, so a number or a UUID column can be searched too,
and `%` and `_` in the term match only themselves. A blank term returns every
row. It runs on PostgreSQL (`ILIKE`) and SQLite (`LIKE`, which ignores case
for ASCII letters only).

## Usage

Loading the gem gives every ActiveRecord model the `searchable_fields` macro;
outside Rails, `require "activerecord/searchable_fields"`.

```ruby
class Person < ApplicationRecord
  searchable_fields %i[first_name last_name email badge_number]
end

Person.search("smith")             # any of the four columns contains "smith"
Person.search("")                  # every person
Person.joins(:team).search("smith").where(teams: {name: "Red"})
```

The columns are qualified with the table name, so the scope keeps working
alongside joins. For ranked full-text search, see `activerecord-search_method`;
to search several terms at once, `activerecord-chainable_search`.

## Installation

```ruby
gem "activerecord-searchable_fields"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-searchable_fields`. It builds the changelog from the
changelog trailers on commits under `activerecord-searchable_fields/`, tags
`activerecord-searchable_fields-v<version>`, and publishes the gem to
rubygems.org.
