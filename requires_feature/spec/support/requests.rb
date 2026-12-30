# frozen_string_literal: true

require "action_controller"
require "action_dispatch/middleware/flash"

module Requests
  ROUTES = ActionDispatch::Routing::RouteSet.new.tap do |routes|
    routes.draw { scope("/app") { root to: ->(_env) { [200, {}, []] } } }
  end

  class FlaggedController < ActionController::Base
    include ROUTES.url_helpers
    include RequiresFeature

    def index = head(:ok)

    def show = head(:ok)

    private

    def feature_enabled?(flag) = request.env.fetch("test.enabled_flags").include?(flag)
  end

  Result = Data.define(:status, :location, :body, :flash)

  def gated_controller(&) = Class.new(FlaggedController, &)

  def get(controller, action, enabled: [], headers: {})
    env = Rack::MockRequest.env_for(
      "http://test.host/#{action}", headers.merge("test.enabled_flags" => enabled)
    )
    response = Rack::MockResponse.new(*controller.action(action).call(env))

    Result.new(
      status: response.status,
      location: response.location,
      body: response.body,
      flash: ActionDispatch::Request.new(env).flash
    )
  end
end
