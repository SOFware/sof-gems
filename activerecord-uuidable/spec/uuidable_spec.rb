# frozen_string_literal: true

RSpec.describe Uuidable do
  it "assigns a v4 UUID on validation when none is set" do
    widget = Widget.new

    expect(widget).to be_valid
    expect(widget.uuid).to match(Uuidable.matcher)
  end

  it "assigns one on save when validation is skipped" do
    widget = Widget.new
    widget.save!(validate: false)

    expect(widget.reload.uuid).to match(Uuidable.matcher)
  end

  it "assigns one in place of a blank value" do
    expect(Widget.create!(uuid: "").uuid).to match(Uuidable.matcher)
  end

  it "keeps a UUID it was given" do
    uuid = SecureRandom.uuid

    expect(Widget.create!(uuid:).uuid).to eq uuid
  end

  it "rejects a value that isn't a UUID" do
    widget = Widget.new(uuid: "not-a-uuid")

    expect(widget).not_to be_valid
    expect(widget.errors[:uuid]).to eq ["must be a valid UUID format"]
  end

  it "leaves models that don't call uuidable alone" do
    plain = Class.new(ActiveRecord::Base) { self.table_name = "widgets" }

    expect(plain.create!.uuid).to be_nil
  end

  describe ".===" do
    it "matches a v4 UUID in any case" do
      uuid = SecureRandom.uuid

      expect(Uuidable === uuid).to be true
      expect(Uuidable === uuid.upcase).to be true
    end

    it "rejects other versions, other strings and nil" do
      others = [SecureRandom.uuid_v7, "#{SecureRandom.uuid}x", nil]

      expect(others.map { Uuidable === it }).to eq [false, false, false]
    end

    it "works as a pattern" do
      record = {id: SecureRandom.uuid}
      matched = case record
      in {id: Uuidable} then true
      else false
      end

      expect(matched).to be true
    end
  end
end
