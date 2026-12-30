# rubocop-sof

RuboCop cops shared across SOFware apps.

## Usage

List the gem under `plugins:` in `.standard.yml` (Standard) or `.rubocop.yml` (RuboCop):

```yaml
plugins:
  - rubocop-sof
```

Then run `bundle exec standardrb` or `bundle exec rubocop` as usual.

Each cop checks only the paths listed below. RuboCop can change those paths in `.rubocop.yml`:

```yaml
SOF/NoSleep:
  Include:
    - spec/browser/**/*
```

Standard keeps a plugin's paths, but `ignore:` in `.standard.yml` can turn a cop off for some:

```yaml
ignore:
  - "spec/features/legacy/**/*":
    - SOF/NoSleep
```

## Cops

- `SOF/NoSleep` checks `spec/features` and `spec/system`. It flags `sleep`, bare or sent to
  `Kernel`; a spec waits with Capybara's `have_*` or `have_no_*` matchers instead.
- `SOF/ZoneUnawareTime` checks `app` and `lib`. It flags `Time.now`, `Date.today`,
  `DateTime.now`, `Time.parse` and `DateTime.parse`, and names the zone-aware call to use.

## Installation

```ruby
gem "rubocop-sof", require: false
```

## Releasing

From this directory, `bundle exec rake release` builds the changelog from the
changelog trailers on commits under `rubocop-sof/`, tags `rubocop-sof-v<version>`,
and pushes the gem to rubygems.org.
