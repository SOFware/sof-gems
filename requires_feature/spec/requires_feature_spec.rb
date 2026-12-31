# frozen_string_literal: true

require "support/requests"

RSpec.describe RequiresFeature do
  include Requests

  describe "requires_feature with the default response" do
    let(:controller) { gated_controller { requires_feature :reports } }

    it "records the declaration on the class" do
      expect(controller.feature_requirements).to contain_exactly(
        have_attributes(
          flag: :reports, otherwise: :redirect, callback: :require_reports_feature
        )
      )
    end

    it "registers a named before_action" do
      filters = controller._process_action_callbacks.map(&:filter)

      expect(filters).to include(:require_reports_feature)
    end

    it "keeps the callback private" do
      expect(controller.private_method_defined?(:require_reports_feature)).to be(true)
    end

    it "leaves the base class without requirements" do
      controller

      expect(Requests::FlaggedController.feature_requirements).to eq([])
    end

    it "runs the action when the flag is on" do
      result = get(controller, :index, enabled: [:reports])

      expect(result.status).to eq(200)
    end

    it "redirects to root when the flag is off" do
      result = get(controller, :index)

      expect(result.status).to eq(302)
      expect(result.location).to eq("http://test.host/app")
      expect(result.flash[:notice]).to be_nil
    end
  end

  describe "otherwise: :not_found" do
    let(:controller) { gated_controller { requires_feature :beta, otherwise: :not_found } }

    it "responds 404 with no body when the flag is off" do
      result = get(controller, :index)

      expect(result.status).to eq(404)
      expect(result.body).to be_empty
    end
  end

  describe "otherwise: :redirect_back" do
    let(:controller) { gated_controller { requires_feature :search, otherwise: :redirect_back } }

    it "redirects to the referer when the flag is off" do
      result = get(controller, :index, headers: {"HTTP_REFERER" => "http://test.host/somewhere"})

      expect(result.location).to eq("http://test.host/somewhere")
    end

    it "falls back to root without a referer" do
      result = get(controller, :index)

      expect(result.location).to eq("http://test.host/app")
    end
  end

  describe "otherwise: :redirect_with_notice" do
    let(:controller) do
      gated_controller { requires_feature :uploads, otherwise: :redirect_with_notice }
    end

    it "sets the notice and redirects to root when the flag is off" do
      result = get(controller, :index)

      expect(result.location).to eq("http://test.host/app")
      expect(result.flash[:notice]).to eq("You are not authorized to access this page.")
    end
  end

  describe "callback options" do
    let(:controller) { gated_controller { requires_feature :reports, only: :index } }

    it "gates the actions only: names" do
      result = get(controller, :index)

      expect(result.location).to eq("http://test.host/app")
    end

    it "runs the actions only: leaves out" do
      result = get(controller, :show)

      expect(result.status).to eq(200)
    end
  end

  describe "two declarations on one controller" do
    let(:controller) do
      gated_controller do
        requires_feature :reports
        requires_feature :exports, otherwise: :not_found
      end
    end

    it "records both" do
      expect(controller.feature_requirements.map(&:flag)).to eq(%i[reports exports])
    end

    it "answers with the first declared gate when both flags are off" do
      result = get(controller, :index)

      expect(result.status).to eq(302)
    end

    it "falls through to the second gate when the first flag is on" do
      result = get(controller, :index, enabled: [:reports])

      expect(result.status).to eq(404)
    end
  end

  describe "a controller that overrides feature_redirect_location" do
    let(:controller) do
      gated_controller do
        requires_feature :reports, otherwise: :redirect_back

        private

        def feature_redirect_location = "/elsewhere"
      end
    end

    it "redirects there when the flag is off" do
      result = get(controller, :index)

      expect(result.location).to eq("http://test.host/elsewhere")
    end
  end

  describe "a controller that inherits its hooks from above the concern" do
    let(:controller) do
      parent = Class.new(ActionController::Base) do
        private

        def feature_enabled?(flag) = request.env.fetch("test.enabled_flags").include?(flag)

        def feature_redirect_location = "/elsewhere"
      end

      Class.new(parent) do
        include RequiresFeature

        requires_feature :reports

        def index = head(:ok)
      end
    end

    it "checks flags through the inherited feature_enabled?" do
      result = get(controller, :index, enabled: [:reports])

      expect(result.status).to eq(200)
    end

    it "redirects to the inherited feature_redirect_location" do
      result = get(controller, :index)

      expect(result.location).to eq("http://test.host/elsewhere")
    end
  end

  describe "a controller without feature_enabled?" do
    let(:controller) do
      Class.new(ActionController::Base) do
        include RequiresFeature

        requires_feature :reports

        def index = head(:ok)
      end
    end

    it "raises NotImplementedError naming the hook" do
      expect { get(controller, :index) }
        .to raise_error(NotImplementedError, /must define feature_enabled\?\(flag\)/)
    end
  end

  describe ".requires_feature declarations the macro rejects" do
    it "refuses an unknown otherwise:" do
      expect {
        gated_controller { requires_feature :reports, otherwise: :shrug }
      }.to raise_error(ArgumentError, /:shrug is not one of :redirect, :not_found/)
    end

    it "refuses a second declaration of the same flag" do
      expect {
        gated_controller do
          requires_feature :reports
          requires_feature :reports, only: :show
        end
      }.to raise_error(ArgumentError, /already requires :reports/)
    end

    it "refuses the same flag as a string" do
      expect {
        gated_controller do
          requires_feature :reports
          requires_feature "reports", only: :show
        end
      }.to raise_error(ArgumentError, /already requires "reports"/)
    end

    it "refuses redeclaring a flag the superclass requires" do
      parent = gated_controller { requires_feature :reports }

      expect {
        Class.new(parent) { requires_feature :reports, only: :show }
      }.to raise_error(ArgumentError, /already requires :reports/)
    end
  end
end
