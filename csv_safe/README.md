# CsvSafe

Neutralize formula injection in CSV exports.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "csv_safe"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
