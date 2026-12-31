# Uuidable

Assign and validate a UUID column on ActiveRecord models.

`uuidable` gives a model with a `uuid` column a random v4 UUID before it is validated or
saved, unless one is already set, and validates that the column holds a v4 UUID.

## Usage

Loading the gem gives every ActiveRecord model the `uuidable` macro; outside Rails,
`require "activerecord/uuidable"`.

```ruby
class Widget < ApplicationRecord
  uuidable
end

Widget.create!.uuid               # => "0b9e5c55-6f1f-4a35-9c3e-3a5d7f0e2b11"
Widget.create!(uuid: known).uuid  # => known
Widget.new(uuid: "nope").valid?   # => false, "must be a valid UUID format"
```

The column can be a string or a native `uuid` column. A native column casts a malformed value
to nil, so there `uuidable` replaces it with a random UUID rather than rejecting it.

`Uuidable.matcher` is the v4 pattern, and `Uuidable` matches with `===`, so the same check
works outside the model:

```ruby
validates :owner_uuid, format: {with: Uuidable.matcher}, allow_nil: true

case payload
in {id: Uuidable => id} then Widget.find_by(uuid: id)
end
```

## Installation

```ruby
gem "activerecord-uuidable"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-uuidable`. It builds the changelog from the changelog
trailers on commits under `activerecord-uuidable/`, tags
`activerecord-uuidable-v<version>`, and publishes the gem to rubygems.org.
