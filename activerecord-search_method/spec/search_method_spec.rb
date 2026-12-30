# frozen_string_literal: true

class Team < ActiveRecord::Base
end

class Person < ActiveRecord::Base
  belongs_to :team, optional: true

  search_method against: %i[first_name last_name],
    associated_against: {team: %i[name key]},
    order_within_rank: "people.first_name ASC"

  search_method :exact_search, against: %i[last_name email], opts: []
  search_method :admin_search, against: %i[first_name], using: :trigram
end

RSpec.describe SearchMethod do
  let(:red) { Team.create!(name: "Red", key: "RD") }
  let!(:ted) { Person.create!(first_name: "Ted", last_name: "Smith", email: "ted@example.com") }
  let!(:susan) do
    Person.create!(first_name: "Susan", last_name: "Smithers", email: "sue@example.com", team: red)
  end
  let!(:sam) { Person.create!(first_name: "Sam", last_name: "Smith", email: "sam@example.com") }

  it "searches by prefix by default" do
    expect(Person.search("smi")).to match_array([sam, susan, ted])
  end

  it "takes negated terms by default" do
    expect(Person.search("smith !ted")).to match_array([sam, susan])
  end

  it "searches the associated columns" do
    expect(Person.search("red")).to eq([susan])
  end

  it "passes other pg_search options through" do
    expect(Person.search("smith").where(last_name: "Smith").map(&:first_name)).to eq(%w[Sam Ted])
  end

  it "turns on only the tsearch options listed in opts" do
    expect(Person.exact_search("smi")).to be_empty
    expect(Person.exact_search("smith")).to match_array([ted, sam])
  end

  it "takes pg_search's using in place of opts" do
    expect(Person.admin_search("Susn")).to eq([susan])
  end

  it "lists the searched fields on the class and each record" do
    expect(Person.search_fields).to eq(["First", "Last", "Team Name/Key"])
    expect(Person.new.search_fields).to eq(["First", "Last", "Team Name/Key"])
  end

  it "leaves searchable_fields, activerecord-searchable_fields' macro, alone" do
    expect(Person).not_to respond_to(:searchable_fields)
  end

  it "joins the searched fields into a placeholder" do
    expect(Person.search_placeholder).to eq("First, Last, Team Name/Key")
  end

  it "keeps each search method's fields apart" do
    expect(Person.exact_search_fields).to eq(%w[Last Email])
    expect(Person.exact_search_placeholder).to eq("Last, Email")
    expect(Person.new.admin_search_fields).to eq(["First"])
  end
end
