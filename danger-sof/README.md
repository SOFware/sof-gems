# DangerSof

Shared Danger checks for SOFware apps.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "danger-sof"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
