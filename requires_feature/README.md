# RequiresFeature

Gate Rails controller actions behind feature flags.

`requires_feature :flag` adds a `before_action` that lets the request through
when the flag is on and answers it otherwise. The gem doesn't care how flags are
stored: the controller says how to check one.

## Usage

Include the concern and define `feature_enabled?(flag)`. With Flipper:

```ruby
class ApplicationController < ActionController::Base
  include RequiresFeature

  private

  def feature_enabled?(flag) = Flipper.enabled?(flag, current_user)
end
```

Anything that answers true or false works, such as a list in an environment
variable:

```ruby
def feature_enabled?(flag) = ENV.fetch("FEATURES", "").split(",").include?(flag.to_s)
```

A controller that includes the concern without defining or inheriting
`feature_enabled?` raises `NotImplementedError` on its first gated request.

Then gate a controller's actions:

```ruby
class ReportsController < ApplicationController
  requires_feature :reports
  requires_feature :report_exports, otherwise: :not_found, only: :export
end
```

When the flag is off, `otherwise:` picks the response:

- `:redirect`, the default, redirects to `feature_redirect_location`.
- `:not_found` responds 404 with an empty body.
- `:redirect_back` redirects to the referer, or to `feature_redirect_location`
  without one.
- `:redirect_with_notice` sets `flash[:notice]` to "You are not authorized to
  access this page." and redirects to `feature_redirect_location`.

Any other option, like `only:`, `except:` or `if:`, goes to `before_action`.
Gates run in the order they're declared. A flag can be declared once per
controller, counting the ones its superclasses declare. Each gate is a private
`before_action` named `require_<flag>_feature`.

`feature_redirect_location` is `root_path` unless you override it:

```ruby
private

def feature_redirect_location = dashboard_path
```

### Checking every gate

`requires_feature/contract` lists the problems with an app's gates: a flag the
app doesn't know, or a gate missing from its controller's callback chain, as
after `skip_before_action`. Eager load first, so every controller is defined:

```ruby
require "requires_feature/contract"

RSpec.describe "feature gates" do
  it "has no problems" do
    Rails.application.eager_load!
    controllers = RequiresFeature::Contract.controllers(
      ApplicationController, under: Rails.root.join("app/controllers")
    )

    expect(RequiresFeature::Contract.problems(controllers, flags: Flipper.features.map(&:key)))
      .to eq([])
  end
end
```

`controllers` returns the named descendants of the base class defined under the
given directory, which leaves out controllers from gems and anonymous ones built
in specs.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "requires_feature"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
