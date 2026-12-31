# sof-gems

SOFware's public Ruby gems. Each top-level directory is one gem with its own
gemspec, version, changelog, and `<gem>-v<version>` release tags.

## Adding a gem

Bring an existing repo in with its history:

```sh
bin/import <gem> <git-url-or-path> [branch]
```

Then delete `<gem>/.github/` and wire the gem's Rakefile to release from here:

```ruby
require_relative "../support/release"

Reissue::Task.create :reissue do |task|
  # ...
  Monorepo.release_as("<gem>", task)
end
```

## Working on a gem

```sh
cd <gem>
bundle install
bundle exec rake
```

## Testing

The Test workflow runs each changed gem's suite and Standard. `gems.yml` holds the
settings that differ from the defaults in `support/gems.rb`: a gem's Rubies, test
command, environment, lint, and release Ruby and checksum.

## Releasing

Run the Release workflow with the gem's directory. It tags `<gem>-v<version>` and
publishes to RubyGems through the gem's trusted publisher.
