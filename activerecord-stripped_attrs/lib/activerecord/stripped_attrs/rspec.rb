# frozen_string_literal: true

RSpec.shared_examples "stripped attrs include" do |attrs|
  attrs.each do |attr|
    it attr do
      object = described_class.new
      object.public_send(:"#{attr}=", " test ")

      expect(object.public_send(attr)).to eq "test"
    end
  end
end
