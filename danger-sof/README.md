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
| A change without a changelog trailer | failure | `changelog:` and below |
| A PR title containing WIP | warning | |
| An empty or very short PR description | warning | `pr_description: true` |
| `app/` or `lib/` changes without spec changes | warning | `missing_tests: true` |
| A PR past 300 or 500 changed lines | warning | `pr_size: false` |
| A migration added without a `db/schema.rb` change | warning | `schema: false` |
| A migration added | message | |

The changelog and missing-test checks skip PRs opened by a bot (`*[bot]` or
`dependabot*`), PRs with a label in `skip_labels:`, and PRs with a commit whose
message contains one of `skip_markers:`, in any case. Setting `CI` or
`DEBUG_DANGER` prints the changelog inputs.

### Changelog

Any commit in the PR can carry the trailer, `Type: description`, where Type is
Added, Changed, Deprecated, Removed, Fixed or Security. By default every change
needs one except those matching `Danger::DangerSof::CHANGELOG_EXEMPT` (the
changelog, README, `.github/`, `.vscode/`, the Dangerfile and YAML whose path
starts with a dot, such as `.rubocop.yml`).

- `changelog: :warn` warns instead of failing; `false` skips the check.
- `changelog_paths:` takes path prefixes; only changes under them need a trailer.
- `changelog_exempt:` replaces the exempt patterns.
- `version_file:` names a file whose VERSION bump alone needs no trailer.

### Examples

Fail on any change without a trailer, except a VERSION bump, and let a label or
a commit marker opt a PR out:

```ruby
sof.check(
  version_file: "lib/my_app/version.rb",
  skip_labels: ["skip-changelog"],
  skip_markers: ["[skip changelog]"]
)
```

Warn only when the public API changes, and warn on thin PRs instead of large
ones:

```ruby
sof.check(
  changelog: :warn,
  changelog_paths: %w[app/graphql/ lib/client/],
  pr_description: true,
  missing_tests: true,
  pr_size: false
)
```

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "danger-sof"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
