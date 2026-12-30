# Que::Patches

Stopgap fixes and opt-in tweaks for Que and que-view.

Each fix has a spec that fails once the upstream release that makes it
unnecessary ships, and the fix then leaves this gem.

## Usage

`gem "que-patches"` loads both fixes.

### Fixes

- `Que::Patches::JSONDeserialization`: que 2.4.1 passes `create_additions` to
  `JSON.parse`. json 3 removed that option, so every enqueue and poll raises
  `ArgumentError`. This fix parses job JSON without the option, which still
  leaves additions off. It retires with the que release that ships
  [que-rb/que#452](https://github.com/que-rb/que/pull/452).
- `Que::Patches::EscapedJobArgs`: que-view 0.4.2 joins job args and marks them
  `html_safe` without escaping them. A job arg that holds markup then runs as
  script on the jobs list and the job page. This fix escapes each arg. In a
  Rails app it is prepended to que-view's helper on every reload, and it does
  nothing when que-view isn't installed. It retires with the que-view release
  that escapes job args.

### Opt-in

Keep finished jobs. Add this line to an initializer:

```ruby
require "que/patches/keep_finished_jobs"
```

When a job finishes cleanly, Que deletes its row. With this line, Que marks the
job finished instead: it sets `finished_at` and keeps the row, so que-view's
Finished tab shows the job. A job that calls `destroy`, `finish` or `expire`
itself still gets what it asked for. You have to prune the kept rows yourself,
for example with a scheduled job that runs
`DELETE FROM que_jobs WHERE finished_at < now() - interval '30 days'`.

Default queue only:

```ruby
class ApplicationJob < ActiveJob::Base
  extend Que::Patches::DefaultQueueOnly
end
```

After this, `queue_as` raises `ArgumentError` in every job that inherits from
`ApplicationJob`. Que workers only work the `default` queue unless they are
started with `--queue-name`, so a job sent to any other queue is never run.

## Installation

```ruby
gem "que-patches"
```

It needs que 2.4 or later within 2.x.

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `que-patches`. It builds the changelog from the changelog trailers on
commits under `que-patches/`, tags `que-patches-v<version>`, and publishes the
gem to rubygems.org.
