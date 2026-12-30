# ZstdJson

Zstandard-compressed JSON requests and responses for Rails.

## Installation

```ruby
gem "zstd_json"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `zstd_json`. It builds the changelog from the changelog trailers on
commits under `zstd_json/`, tags `zstd_json-v<version>`, and publishes the gem
to rubygems.org.
