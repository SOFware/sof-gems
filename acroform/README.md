# Acroform

Fill and inspect PDF forms (AcroForm) with HexaPDF.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "acroform"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
