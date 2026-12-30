# ZstdJson

Zstandard-compressed JSON requests and responses for Rails.

A JSON API client can send its request bodies compressed with zstd and ask for
compressed responses. ZstdJson lets a Rails app read the first and answer the
second, while plain JSON clients keep working unchanged.

## Usage

Adding the gem is enough for requests. Its railtie wraps the JSON parameter
parser, so a `Content-Type: application/json` body compressed with zstd parses
into `params` like plain JSON. A body that isn't zstd is parsed as it arrives.
No `Content-Encoding` header is needed on the request.

For responses, include `ZstdJson::Rendering` in a controller and call
`render_zstd_json` where you would call `render json:`. It takes the same
options:

```ruby
class GraphqlController < ApplicationController
  include ZstdJson::Rendering

  def execute
    result = Schema.execute(params[:query], variables: params[:variables])
    render_zstd_json result
  end
end
```

When the request sends `Accept-Encoding: zstd`, the response carries
`Content-Encoding: zstd` and the JSON body compressed with zstd. The header has
to be exactly `zstd`: a client listing several encodings, as browsers do, gets
plain JSON. Either way, `Vary` lists `Accept-Encoding` so caches keep the two
apart.

A client using Net::HTTP and the zstd-ruby gem:

```ruby
response = http.post("/graphql", Zstd.compress(JSON.generate(payload)),
  "Content-Type" => "application/json", "Accept-Encoding" => "zstd")
body = (response["Content-Encoding"] == "zstd") ? Zstd.decompress(response.body) : response.body
JSON.parse(body)
```

## Installation

```ruby
gem "zstd_json"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `zstd_json`. It builds the changelog from the changelog trailers on
commits under `zstd_json/`, tags `zstd_json-v<version>`, and publishes the gem
to rubygems.org.
