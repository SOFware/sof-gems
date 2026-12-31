# frozen_string_literal: true

module ZstdJson
  module Rendering
    private

    def render_zstd_json(object, **options)
      render(json: object, **options)
      vary = response.headers["Vary"].presence
      response.headers["Vary"] = [vary, "Accept-Encoding"].compact.join(", ")
      return unless request.headers["Accept-Encoding"] == "zstd"

      response.headers["Content-Encoding"] = "zstd"
      self.response_body = Zstd.compress(response.body)
    end
  end
end
