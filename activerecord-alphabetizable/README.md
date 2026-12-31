# Alphabetizable

Case-insensitive alphabetical ordering for ActiveRecord models.

`alphabetizable` gives a model an `alphabetized` scope that orders by its `name`, or by the
columns you list, ignoring case. `id` and any column ending in `_id` are ordered as they are.

## Usage

Loading the gem gives every ActiveRecord model the `alphabetizable` macro; outside Rails,
`require "activerecord/alphabetizable"`.

```ruby
class Person < ApplicationRecord
  alphabetizable
end

class Member < ApplicationRecord
  alphabetizable order_by: %i[last_name first_name]
end

Person.alphabetized.pluck(:name)    # => ["alpha", "Baker", "Chaplin"]
Member.where(active: true).alphabetized
```

The scope selects `LOWER(<column>) AS lower_<column>` beside the record's own columns, so
each record also answers `lower_name`, and a `distinct` query can still order by the lowered
value. PostgreSQL rejects a `SELECT DISTINCT` ordered by an expression it doesn't select.
That extra column also means a bare `count` builds invalid SQL, so count the scope with
`count(:all)` or `size`.

## Installation

```ruby
gem "activerecord-alphabetizable"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-alphabetizable`. It builds the changelog from the changelog
trailers on commits under `activerecord-alphabetizable/`, tags
`activerecord-alphabetizable-v<version>`, and publishes the gem to
rubygems.org.
