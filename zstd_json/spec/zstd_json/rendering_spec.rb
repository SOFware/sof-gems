# frozen_string_literal: true

require "action_controller"

RSpec.describe ZstdJson::Rendering do
  let(:controller) do
    Class.new(ActionController::API) do
      include ZstdJson::Rendering

      def show
        render_zstd_json({name: "value"}, status: :created)
      end
    end
  end

  def get_show(headers = {})
    status, headers, body = controller.action(:show).call(Rack::MockRequest.env_for("/", headers))
    [status, headers, body.each.to_a.join]
  end

  it "compresses the JSON body when the request accepts zstd" do
    status, headers, body = get_show("HTTP_ACCEPT_ENCODING" => "zstd")

    aggregate_failures do
      expect(status).to eq(201)
      expect(headers["content-encoding"]).to eq("zstd")
      expect(headers["content-type"]).to start_with("application/json")
      expect(JSON.parse(Zstd.decompress(body))).to eq("name" => "value")
    end
  end

  it "renders plain JSON when the request does not mention zstd" do
    status, headers, body = get_show

    aggregate_failures do
      expect(status).to eq(201)
      expect(headers).not_to have_key("content-encoding")
      expect(JSON.parse(body)).to eq("name" => "value")
    end
  end

  it "renders plain JSON when zstd is only one of several accepted encodings" do
    _, headers, body = get_show("HTTP_ACCEPT_ENCODING" => "gzip, deflate, br, zstd")

    aggregate_failures do
      expect(headers).not_to have_key("content-encoding")
      expect(JSON.parse(body)).to eq("name" => "value")
    end
  end

  it "adds Accept-Encoding to the Vary header Rails sets, whether or not it compresses" do
    responses = [{"HTTP_ACCEPT_ENCODING" => "zstd"}, {}].map do |encoding|
      get_show({"HTTP_ACCEPT" => "application/json"}.merge(encoding))
    end
    varies = responses.map { |_, headers, _| headers["vary"].split(", ") }

    expect(varies).to all(include("Accept", "Accept-Encoding"))
  end

  it "keeps the helper out of the controller's actions" do
    expect(controller.action_methods).not_to include("render_zstd_json")
  end
end
