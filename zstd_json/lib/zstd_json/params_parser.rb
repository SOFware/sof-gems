# frozen_string_literal: true

module ZstdJson
  class ParamsParser
    def initialize(parser)
      @parser = parser
    end

    def call(raw_post)
      @parser.call(decompress(raw_post))
    end

    private

    def decompress(raw_post)
      Zstd.decompress(raw_post)
    rescue
      raw_post
    end
  end
end
