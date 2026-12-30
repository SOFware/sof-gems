# RequiresFeature

Gate Rails controller actions behind feature flags.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "requires_feature"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
