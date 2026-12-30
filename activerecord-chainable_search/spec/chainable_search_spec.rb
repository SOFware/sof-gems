# frozen_string_literal: true

RSpec.describe ChainableSearch do
  let(:document) do
    Class.new(ActiveRecord::Base) do
      self.table_name = "documents"
      scope :search, ->(term) { where(title: term).or(where(body: term)) }
      chainable_search
    end
  end

  let!(:manual) { document.create!(title: "Flight manual", body: "Checklists") }
  let!(:guide) { document.create!(title: "Flight guide", body: "Routes") }
  let!(:notes) do
    document.create!(title: "Maintenance notes", body: "Checklists", published: false)
  end

  it "returns the model from the macro" do
    expect(document.chainable_search).to eq(document)
  end

  it "can be included instead of declared" do
    model = Class.new(ActiveRecord::Base) do
      self.table_name = "documents"
      scope :search, ->(term) { where(title: term) }
      include ChainableSearch
    end

    expect(model.chained_search("Flight guide").pluck(:title)).to eq(["Flight guide"])
  end

  it "returns every record for a blank search" do
    expect(document.chained_search(nil)).to match_array([manual, guide, notes])
    expect(document.chained_search(" ")).to match_array([manual, guide, notes])
  end

  it "searches a single term" do
    expect(document.chained_search("Checklists")).to match_array([manual, notes])
  end

  it "narrows by each semicolon-separated term in turn" do
    expect(document.chained_search("Flight manual;Checklists")).to eq([manual])
  end

  it "ignores blank terms and surrounding spaces" do
    expect(document.chained_search(" Checklists ; ;Flight manual ;")).to eq([manual])
  end

  it "chains onto a relation" do
    expect(document.where(published: true).chained_search("Checklists")).to eq([manual])
  end
end
