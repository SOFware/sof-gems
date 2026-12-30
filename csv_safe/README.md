# CsvSafe

Neutralize formula injection in CSV exports.

Spreadsheet apps run a cell that opens with `=`, `+`, `-`, `@`, a tab or a
carriage return as a formula, so a crafted name or note in an export can
execute when someone opens the file. CsvSafe quotes those cells so they show
as text. Cells that aren't strings pass through unchanged.

## Usage

```ruby
CsvSafe.sanitize("=1+2")           # => "'=1+2"
CsvSafe.row(["=cmd", "safe", 5])   # => ["'=cmd", "safe", 5]
CsvSafe.generate_line(["=cmd", 5]) # => "'=cmd,5\n"

CSV.generate { |csv| csv << CsvSafe.row(values) }
```

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "csv_safe"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
