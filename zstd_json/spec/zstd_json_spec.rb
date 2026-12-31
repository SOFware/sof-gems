# frozen_string_literal: true

RSpec.describe ZstdJson do
  around do |example|
    installed = ActionDispatch::Request.parameter_parsers
    ActionDispatch::Request.parameter_parsers = ActionDispatch::Http::Parameters::DEFAULT_PARSERS
    example.run
  ensure
    ActionDispatch::Request.parameter_parsers = installed
  end

  def json_parser = ActionDispatch::Request.parameter_parsers.fetch(:json)

  describe ".install" do
    it "lets JSON requests send their body compressed with zstd" do
      described_class.install
      body = Zstd.compress(%({"name":"value"}))
      env = Rack::MockRequest.env_for("/", method: "POST", input: body)
        .merge("CONTENT_TYPE" => "application/json")

      expect(ActionDispatch::Request.new(env).request_parameters).to eq("name" => "value")
    end

    it "leaves an installed parser in place when it runs again" do
      described_class.install
      installed = json_parser
      described_class.install

      expect(json_parser).to be(installed)
    end
  end
end
