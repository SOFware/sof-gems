# StrippedAttrs

Strip surrounding whitespace from ActiveRecord attributes on assignment.

`stripped_attrs` strips leading and trailing whitespace from a string as each named
attribute is assigned, so `" Smith "` is stored as `"Smith"`. Nil and other values pass
through unchanged.

## Usage

Loading the gem gives every ActiveRecord model the `stripped_attrs` macro; outside Rails,
`require "activerecord/stripped_attrs"`.

```ruby
class Person < ApplicationRecord
  stripped_attrs %i[first_name last_name email]
end

Person.new(last_name: "  Smith\n").last_name  # => "Smith"
```

The setters live in a module the model includes, `Person::AttributeStripper`, so a setter
the model defines itself runs first and reaches the stripping when it calls `super`:

```ruby
def email=(value)
  super(value&.downcase)
end
```

A subclass that calls `stripped_attrs` gets its own module and keeps its parent's. An abstract
class can't call it.

### RSpec

An opt-in shared example checks each attribute strips:

```ruby
# spec/rails_helper.rb
require "activerecord/stripped_attrs/rspec"

# spec/models/person_spec.rb
RSpec.describe Person do
  it_behaves_like "stripped attrs include", %i[first_name last_name email]
end
```

## Installation

```ruby
gem "activerecord-stripped_attrs"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-stripped_attrs`. It builds the changelog from the changelog
trailers on commits under `activerecord-stripped_attrs/`, tags
`activerecord-stripped_attrs-v<version>`, and publishes the gem to
rubygems.org.
