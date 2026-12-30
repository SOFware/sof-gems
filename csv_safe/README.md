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
gem "csv_safe"
```

## Releasing

From this directory, `bundle exec rake release` builds the changelog from the
changelog trailers on commits under `csv_safe/`, tags `csv_safe-v<version>`,
and pushes the gem to rubygems.org.
