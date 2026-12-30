# ChainableSearch

Run an ActiveRecord search scope once per semicolon-separated term.

## Installation

```ruby
gem "activerecord-chainable_search"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activerecord-chainable_search`. It builds the changelog from the
changelog trailers on commits under `activerecord-chainable_search/`, tags
`activerecord-chainable_search-v<version>`, and publishes the gem to
rubygems.org.
