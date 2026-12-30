# frozen_string_literal: true

require "support/requests"
require "requires_feature/contract"
require_relative "../fixtures/controllers/listed_controller"

RSpec.describe RequiresFeature::Contract do
  include Requests

  describe ".controllers" do
    let(:fixtures) { Pathname(__dir__).join("../fixtures/controllers").expand_path }

    def listed = described_class.controllers(ActionController::Base, under: fixtures)

    it "lists the named controllers defined under the directory" do
      expect(listed).to eq([ListedController])
    end

    it "leaves out named controllers defined elsewhere" do
      expect(listed).not_to include(Requests::FlaggedController)
    end

    it "leaves out a sibling directory that shares the name's prefix" do
      sibling = Pathname(fixtures.to_s.delete_suffix("s"))

      expect(described_class.controllers(ActionController::Base, under: sibling)).to eq([])
    end

    it "takes the directory relative to the working directory" do
      relative = fixtures.relative_path_from(Pathname.pwd)

      expect(described_class.controllers(ActionController::Base, under: relative))
        .to eq([ListedController])
    end

    it "leaves out anonymous controllers" do
      gated_controller { requires_feature :reports }

      expect(listed).to eq([ListedController])
    end

    it "leaves out a controller whose name has no constant" do
      gated_controller { define_singleton_method(:name) { "StrayController" } }

      expect(listed).to eq([ListedController])
    end
  end

  describe ".problems" do
    def controller_named(name, &body)
      gated_controller do
        define_singleton_method(:name) { name }
        class_eval(&body)
      end
    end

    it "reports a flag the known flags leave out" do
      controller = controller_named("UnknownFlagController") { requires_feature :no_such_flag }

      expect(described_class.problems([controller], flags: %w[reports])).to eq([
        "UnknownFlagController requires :no_such_flag, which is not a known flag"
      ])
    end

    it "reports a gate skipped out of the callback chain" do
      controller = controller_named("SkippedGateController") do
        requires_feature :reports
        skip_before_action :require_reports_feature
      end

      expect(described_class.problems([controller], flags: %w[reports])).to eq([
        "SkippedGateController declares :reports but its callback chain has no gate for it"
      ])
    end

    it "reports nothing for a sound declaration" do
      controller = controller_named("SoundGateController") do
        requires_feature :reports, otherwise: :not_found, only: :index
      end

      expect(described_class.problems([controller], flags: %w[reports])).to eq([])
    end

    it "takes the known flags as symbols too" do
      controller = controller_named("SymbolFlagController") { requires_feature :reports }

      expect(described_class.problems([controller], flags: %i[reports])).to eq([])
    end
  end
end
