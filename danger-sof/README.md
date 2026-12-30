# DangerSof

Shared Danger checks for SOFware apps.

## Usage

With the gem in the same Gemfile group as `danger`, call `sof.check` in the
Dangerfile:

```ruby
sof.check
```

It runs these checks:

| Check | Reports | Option |
| --- | --- | --- |
| `debugger`, `binding.pry` or `binding.irb` added to a Ruby file | failure | |
| A focused or skipped spec (`fit`, `xit`, ...) added | failure | `focused_tests: false` |

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "danger-sof"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
