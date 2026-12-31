# frozen_string_literal: true

RSpec.describe ZstdJson::ParamsParser do
  subject(:parser) { described_class.new(->(raw_post) { {"read" => raw_post} }) }

  it "decompresses a zstd body before the wrapped parser reads it" do
    expect(parser.call(Zstd.compress(%({"name":"value"})))).to eq("read" => %({"name":"value"}))
  end

  it "hands a body that is not zstd to the wrapped parser unchanged" do
    expect(parser.call(%({"name":"value"}))).to eq("read" => %({"name":"value"}))
  end
end
