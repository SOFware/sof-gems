# frozen_string_literal: true

require "rubocop"
require_relative "sof/version"
require_relative "sof/plugin"
require_relative "cop/sof/no_sleep"
require_relative "cop/sof/zone_unaware_time"

module RuboCop
  module SOF
  end
end
