# frozen_string_literal: true

require "standard"

RSpec.describe RuboCop::SOF::Plugin, :isolated_environment, :restore_configuration do
  def rubocop_config
    File.write(".rubocop.yml", "plugins:\n  - rubocop-sof\n")
    RuboCop::ConfigLoader.configuration_from_file(".rubocop.yml")
  end

  def standard_config
    File.write(".standard.yml", "plugins:\n  - rubocop-sof\n")
    Standard::BuildsConfig.new.call([]).rubocop_config_store.for_pwd
  end

  def checked_paths(config, cop_class, paths)
    return [] unless config.for_cop(cop_class)["Enabled"] == true

    cop = cop_class.new(config)
    paths.select { |path| cop.relevant_file?(File.expand_path(path)) }
  end

  it "loads into RuboCop from plugins:" do
    expect(rubocop_config.loaded_plugins).to include(an_instance_of(described_class))
  end

  it "loads into Standard from plugins:" do
    expect { standard_config }.not_to raise_error
  end

  describe "SOF/NoSleep" do
    let(:paths) do
      %w[
        spec/features/sign_in_spec.rb spec/system/sign_in_spec.rb
        spec/models/user_spec.rb app/models/user.rb
      ]
    end

    it "checks feature and system specs only, under RuboCop and under Standard" do
      aggregate_failures do
        [rubocop_config, standard_config].each do |config|
          expect(checked_paths(config, RuboCop::Cop::SOF::NoSleep, paths))
            .to eq(%w[spec/features/sign_in_spec.rb spec/system/sign_in_spec.rb])
        end
      end
    end
  end

  describe "SOF/ZoneUnawareTime" do
    let(:paths) { %w[app/models/user.rb lib/tasks/import.rb spec/models/user_spec.rb] }

    it "checks app and lib only, under RuboCop and under Standard" do
      aggregate_failures do
        [rubocop_config, standard_config].each do |config|
          expect(checked_paths(config, RuboCop::Cop::SOF::ZoneUnawareTime, paths))
            .to eq(%w[app/models/user.rb lib/tasks/import.rb])
        end
      end
    end
  end
end
