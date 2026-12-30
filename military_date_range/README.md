# MilitaryDateRange

Compact military-style formatting for date and time ranges.

MilitaryDateRange writes a start and an end as one short string: day, month and
year in that order, 24-hour `hhmm` clock times, and the month or year written
once when both endpoints share it.

## Usage

```ruby
require "military_date_range"

MilitaryDateRange.new(Date.new(2013, 9, 24), Date.new(2013, 9, 25)).result
# => "24-25 Sep 2013"

MilitaryDateRange.new("2013-09-24", "2013-10-24").result
# => "24 Sep - 24 Oct 2013"

MilitaryDateRange.new(Time.new(2013, 9, 24, 9), Time.new(2013, 9, 24, 17)).result
# => "24 Sep 2013, 0900 - 1700"
```

Both endpoints are dates (`Date`, or a `String` that `Date.parse` reads) or both
are times (`Time`, `DateTime`, `ActiveSupport::TimeWithZone`). Mixing a date
with a time, or passing `nil`, raises `ArgumentError`.

| Range                  | Dates                       | Times                                 |
| ---------------------- | --------------------------- | ------------------------------------- |
| Same day               | `24 Sep 2013`               | `24 Sep 2013, 0900 - 1700`            |
| Same instant           |                             | `24 Sep 2013 0900`                    |
| Same month             | `24-25 Sep 2013`            | `24 Sep 0900 - 25 Sep 2013 1700`      |
| Same year, other month | `24 Sep - 24 Oct 2013`      | `24 Sep 0900 - 24 Oct 2013 1700`      |
| Different years        | `24 Sep 2013 - 24 Sep 2014` | `24 Sep 2013 0900 - 24 Sep 2014 0900` |
| Day 1-9                | `" 4 Sep 2013"`             | `" 4 Sep 2013, 0900 - 1700"`          |

Days 1-9 take a leading space, as `strftime("%e")` pads them, everywhere except
the same-month date range: `"4-5 Sep 2013"`.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "military_date_range"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
