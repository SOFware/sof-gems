# Filterable

Filter ActiveRecord models by a hash of column values.

`Model.filter(criteria)` narrows a model by a hash of column names to values,
such as the filter argument of an API query. Each column narrows the result,
and a list of values for one column matches any of them. How a value matches
depends on the column type:

- `string` and `text` columns match the whole value, ignoring case (`ILIKE`
  on PostgreSQL), and `%` and `_` in the value match only themselves
- `datetime` columns match every row on the value's day, taken in the
  database time zone
- any other column matches exactly, through the attribute type, so enums take
  their names

## Usage

Loading the gem gives every ActiveRecord model the `filterable` macro; outside
Rails, `require "activerecord/filterable"`.

```ruby
class Person < ApplicationRecord
  filterable
end

Person.filter(first_name: "ted")                   # first_name is Ted, any case
Person.filter(first_name: %w[ted susan], age: 40)  # Ted or Susan, aged 40
Person.filter(joined_at: "2026-01-06")             # joined that day
Person.filter(role: :admin)                        # an enum, by name
Person.filter(nil)                                 # every person
Person.where(active: true).filter(age: 40)         # chains like a scope
```

`filterable` returns the model and is the same as `include Filterable`. A
column the model does not have raises `ArgumentError`, `nil` matches a NULL
column, and an empty list of values matches nothing. Given a block, `filter`
is still `Enumerable#filter`.

## Installation

```ruby
gem "activerecord-filterable"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-filterable`. It builds the changelog from the changelog
trailers on commits under `activerecord-filterable/`, tags
`activerecord-filterable-v<version>`, and publishes the gem to rubygems.org.
