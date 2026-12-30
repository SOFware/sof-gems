# frozen_string_literal: true

RSpec.describe Filterable do
  let(:person) do
    Class.new(ActiveRecord::Base) do
      self.table_name = "people"
      enum :role, {member: 0, admin: 1}
      filterable

      def self.name = "Person"
    end
  end

  let!(:ted) do
    person.create!(name: "Ted", bio: "Pilot", age: 30, role: :admin,
      joined_at: Time.utc(2026, 1, 5, 2))
  end
  let!(:susan) do
    person.create!(name: "Susan", bio: "Navigator", age: 40, role: :member,
      joined_at: Time.utc(2026, 1, 6, 12))
  end
  let!(:susanne) do
    person.create!(name: "Susanne", bio: "Navigator, retired", age: 40, role: :member,
      joined_at: Time.utc(2026, 1, 6, 23))
  end

  it "returns the model from the macro" do
    expect(person.filterable).to eq(person)
  end

  it "can be included instead of declared" do
    model = Class.new(ActiveRecord::Base) do
      self.table_name = "people"
      include Filterable
    end

    expect(model.filter(age: 30).pluck(:name)).to eq(["Ted"])
  end

  it "returns every record without criteria" do
    expect(person.filter).to match_array([ted, susan, susanne])
    expect(person.filter({})).to match_array([ted, susan, susanne])
  end

  it "matches a string column whole and regardless of case" do
    expect(person.filter(name: "susan")).to eq([susan])
  end

  it "reads % and _ in a string value as themselves" do
    percent = person.create!(name: "100%")
    person.create!(name: "1000")
    underscored = person.create!(name: "a_b")
    person.create!(name: "axb")

    expect(person.filter(name: "100%")).to eq([percent])
    expect(person.filter(name: "a_b")).to eq([underscored])
  end

  it "matches a text column whole and regardless of case" do
    expect(person.filter(bio: "NAVIGATOR")).to eq([susan])
  end

  it "matches a datetime column on the day of the value" do
    expect(person.filter(joined_at: "2026-01-06")).to match_array([susan, susanne])
    expect(person.filter(joined_at: Date.new(2026, 1, 5))).to eq([ted])
  end

  it "takes the day of a datetime value in the database time zone" do
    expect(person.filter(joined_at: "2026-01-04 20:00:00 -0600")).to eq([ted])
  end

  it "matches any other column exactly, through its type" do
    expect(person.filter(age: "40")).to match_array([susan, susanne])
    expect(person.filter(role: :admin)).to eq([ted])
  end

  it "matches any of several values for one column" do
    expect(person.filter(name: %w[ted susan])).to match_array([ted, susan])
  end

  it "matches every column given" do
    expect(person.filter(age: 40, name: %w[ted susanne])).to eq([susanne])
  end

  it "matches a NULL column for nil, alone or in a list" do
    nobody = person.create!

    expect(person.filter(name: nil)).to eq([nobody])
    expect(person.filter(joined_at: [nil, "2026-01-05"])).to match_array([nobody, ted])
  end

  it "matches nothing for an empty list of values" do
    expect(person.filter(name: [])).to be_empty
  end

  it "chains onto a relation" do
    expect(person.where(age: 40).filter(name: "susan")).to eq([susan])
  end

  it "keeps Enumerable#filter for a block" do
    expect(person.where(age: 40).filter { |p| p.name.end_with?("e") }).to eq([susanne])
  end

  it "raises for a column the model does not have" do
    expect { person.filter(nickname: "Ted") }
      .to raise_error(ArgumentError, "Person has no nickname column")
  end
end
