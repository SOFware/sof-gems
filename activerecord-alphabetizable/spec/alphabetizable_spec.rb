# frozen_string_literal: true

RSpec.describe Alphabetizable do
  def model(**options)
    Class.new(ActiveRecord::Base) do
      self.table_name = "people"
      alphabetizable(**options)
    end
  end

  it "orders by name, ignoring case, by default" do
    people = model
    %w[Chaplin alpha Baker].each { |name| people.create!(name:) }

    expect(people.alphabetized.pluck(:name)).to eq %w[alpha Baker Chaplin]
  end

  it "orders by each column in turn" do
    people = model(order_by: %i[last_name first_name])
    [%w[Aa Cc], %w[Bb aa], %w[Bb Bb], %w[aa bb]].each do |last_name, first_name|
      people.create!(last_name:, first_name:)
    end

    expect(people.alphabetized.pluck(:last_name, :first_name))
      .to eq [%w[aa bb], %w[Aa Cc], %w[Bb aa], %w[Bb Bb]]
  end

  it "selects each lowered column beside the record's own" do
    people = model
    people.create!(name: "Alpha")

    expect(people.alphabetized.first).to have_attributes(name: "Alpha", lower_name: "alpha")
  end

  it "orders id columns as they are" do
    people = model(order_by: %i[team_id name id])
    [[2, "alpha"], [1, "Charlie"], [1, "bravo"]].each do |team_id, name|
      people.create!(team_id:, name:)
    end

    expect(people.alphabetized.pluck(:team_id, :name))
      .to eq [[1, "bravo"], [1, "Charlie"], [2, "alpha"]]
    expect(people.alphabetized.first.attributes).not_to include("lower_team_id", "lower_id")
  end

  it "takes the order_by column as a string" do
    people = model(order_by: "last_name")
    %w[beta Alpha].each { |last_name| people.create!(last_name:) }

    expect(people.alphabetized.pluck(:last_name)).to eq %w[Alpha beta]
  end

  it "counts with count(:all)" do
    people = model
    %w[alpha Baker].each { |name| people.create!(name:) }

    expect(people.alphabetized.count(:all)).to eq 2
  end

  it "selects the lowered column so a distinct query can order by it" do
    sql = model.distinct.alphabetized.to_sql

    expect(sql).to include(%(LOWER("people"."name") AS lower_name))
      .and include(%(ORDER BY LOWER("people"."name") ASC))
  end
end
