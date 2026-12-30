# frozen_string_literal: true

require "action_controller/railtie"

class ZstdJsonEchoController < ActionController::API
  include ZstdJson::Rendering

  def create
    render_zstd_json(request.request_parameters)
  end
end

class ZstdJsonTestApp < Rails::Application
  config.eager_load = false
  config.logger = Logger.new(nil)
  config.secret_key_base = "0" * 64
  config.hosts.clear
  routes.append { post "/echo" => "zstd_json_echo#create" }
end

RSpec.describe ZstdJson::Railtie do
  before(:context) { ZstdJsonTestApp.initialize! unless ZstdJsonTestApp.initialized? }

  def post_echo(body, headers = {})
    env = Rack::MockRequest.env_for("/echo", method: "POST", input: body)
    ZstdJsonTestApp.call(env.merge("CONTENT_TYPE" => "application/json", **headers))
  end

  it "accepts a zstd body and answers in zstd when the client asks for it" do
    status, headers, body = post_echo(Zstd.compress(%({"name":"value"})),
      "HTTP_ACCEPT_ENCODING" => "zstd")

    aggregate_failures do
      expect(status).to eq(200)
      expect(headers["content-encoding"]).to eq("zstd")
      expect(JSON.parse(Zstd.decompress(body.each.to_a.join))).to eq("name" => "value")
    end
  end

  it "still serves plain JSON requests and responses" do
    status, headers, body = post_echo(%({"name":"value"}))

    aggregate_failures do
      expect(status).to eq(200)
      expect(headers).not_to have_key("content-encoding")
      expect(JSON.parse(body.each.to_a.join)).to eq("name" => "value")
    end
  end
end
