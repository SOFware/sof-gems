# frozen_string_literal: true

RSpec.describe Que::Patches::JSONDeserialization do
  it "parses job JSON with symbolized keys" do
    expect(Que.deserialize_json('{"args":[1]}')).to eq(args: [1])
  end

  it "is still needed; drop it once que stops passing create_additions to JSON.parse" do
    original = Que::Utils::JSONSerialization
      .instance_method(:deserialize_json).super_method.bind(Que)

    expect { original.call("{}") }.to raise_error(ArgumentError, /create_additions/)
  end
end
