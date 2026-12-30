# Que::Patches

Stopgap fixes and opt-in tweaks for Que and que-view.

## Installation

```ruby
gem "que-patches"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `que-patches`. It builds the changelog from the changelog trailers on
commits under `que-patches/`, tags `que-patches-v<version>`, and publishes the
gem to rubygems.org.
