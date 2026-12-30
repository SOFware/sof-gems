# frozen_string_literal: true

class Team < ActiveRecord::Base
end

class Person < ActiveRecord::Base
  belongs_to :team, optional: true
  searchable_fields %i[name email badge]
end

RSpec.describe SearchableFields do
  let(:red) { Team.create!(name: "Red") }
  let!(:ted) { Person.create!(name: "Ted Lane", email: "ted@example.com", badge: 1234, team: red) }
  let!(:susan) { Person.create!(name: "Susan Park", email: "sp@example.com", badge: 5678) }

  it "returns every record for a blank search" do
    expect(Person.search(nil)).to match_array([ted, susan])
    expect(Person.search(" ")).to match_array([ted, susan])
  end

  it "matches part of any field, ignoring case" do
    expect(Person.search("PARK")).to eq([susan])
    expect(Person.search("ted@")).to eq([ted])
  end

  it "matches a column that is not text through its text form" do
    expect(Person.search("23")).to eq([ted])
  end

  it "reads % and _ in the term as themselves" do
    percent = Person.create!(name: "100% Club")
    Person.create!(name: "1000 Club")
    underscored = Person.create!(name: "a_b")
    Person.create!(name: "axb")

    expect(Person.search("0%")).to eq([percent])
    expect(Person.search("a_b")).to eq([underscored])
  end

  it "qualifies its columns, so it searches alongside a join" do
    expect(Person.joins(:team).where(teams: {name: "Red"}).search("lane")).to eq([ted])
  end

  it "takes a single field" do
    model = Class.new(ActiveRecord::Base) do
      self.table_name = "people"
      searchable_fields :email
    end

    expect(model.search("sp@").pluck(:name)).to eq(["Susan Park"])
    expect(model.search("Park")).to be_empty
  end
end
