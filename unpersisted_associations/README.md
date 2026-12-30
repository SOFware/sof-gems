# UnpersistedAssociations

Let has_one readers answer on unsaved records.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "unpersisted_associations"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
