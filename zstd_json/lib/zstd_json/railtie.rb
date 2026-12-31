# frozen_string_literal: true

module ZstdJson
  class Railtie < Rails::Railtie
    initializer "zstd_json.params_parser" do
      ActiveSupport.on_load(:action_dispatch_request) { ZstdJson.install }
    end
  end
end
