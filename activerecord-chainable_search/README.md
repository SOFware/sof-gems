# ChainableSearch

Run an ActiveRecord search scope once per semicolon-separated term.

`Model.chained_search("flight; manual")` splits a search box entry on `;`,
drops blank terms, and passes each term to the model's `search` scope in
turn, so every term narrows the result. Any `search` works: a plain `scope`,
a class method that returns a relation, or one declared with
`activerecord-searchable_fields` or `activerecord-search_method`.

## Usage

Loading the gem gives every ActiveRecord model the `chainable_search` macro;
outside Rails, `require "activerecord/chainable_search"`.

```ruby
class Document < ApplicationRecord
  scope :search, ->(term) { where("title ILIKE ?", "%#{term}%") }
  chainable_search
end

Document.chained_search("flight; manual")  # Document.search("flight").search("manual")
Document.chained_search("")                # every document
Document.published.chained_search("flight; manual")
```

`chainable_search` returns the model and is the same as
`include ChainableSearch`.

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
