# StrippedAttrs

Strip surrounding whitespace from ActiveRecord attributes on assignment.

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
