# frozen_string_literal: true

require "json"
require "que"

module Que
  module Patches
    module JSONDeserialization
      def deserialize_json(json) = ::JSON.parse(json, symbolize_names: true)
    end
  end
end

Que::Utils::JSONSerialization.prepend(Que::Patches::JSONDeserialization)
