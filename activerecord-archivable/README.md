# Archivable

Soft delete, restore and hard delete for ActiveRecord models.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "activerecord-archivable"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
