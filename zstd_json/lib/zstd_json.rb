# frozen_string_literal: true

require "action_dispatch"
require "rails/railtie"
require "zstd-ruby"
require_relative "zstd_json/version"
require_relative "zstd_json/params_parser"
require_relative "zstd_json/rendering"
require_relative "zstd_json/railtie"

module ZstdJson
  def self.install
    parsers = ActionDispatch::Request.parameter_parsers
    json = parsers.fetch(:json)
    return if json.is_a?(ParamsParser)

    ActionDispatch::Request.parameter_parsers = parsers.merge(json: ParamsParser.new(json))
  end
end
