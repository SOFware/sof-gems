# frozen_string_literal: true

require "aggregate_fields/contract"

module ContractFixtures
  class Thing
    extend AggregateFields

    identity_keys :thing_id

    field :thing_id, :uuid
    field :name, :string, key: true
    field :retired, :bool, key: true
    field :tags, :tags, default: -> { [] }
  end

  class Fieldless
    extend AggregateFields
  end
end

RSpec.describe AggregateFields::Contract do
  subject(:contract) { described_class.new(samples: {uuid: -> { "a-uuid" }}) }

  let(:thing) { ContractFixtures::Thing }

  it "finds the named classes that declare a field" do
    anonymous = Class.new(thing)

    expect(contract.aggregates).to include(thing)
    expect(contract.aggregates).not_to include(ContractFixtures::Fieldless, anonymous)
  end

  it "finds nothing wrong with a sound aggregate" do
    expect(contract.problems(thing)).to eq([])
  end

  it "builds the sample from each field's default or the sample for its type" do
    expect(contract.sample(thing))
      .to have_attributes(thing_id: "a-uuid", name: "sample", retired: true, tags: [])
  end

  it "samples integers and times without being given them" do
    counted = Class.new do
      extend AggregateFields

      field :count, :integer
      field :seen_at, :time
    end

    expect(described_class.new.sample(counted))
      .to have_attributes(count: 1, seen_at: Time.utc(2026, 1, 2, 12))
  end

  it "reports a type with no sample" do
    expect(described_class.new.problems(thing)).to eq(["no sample for uuid"])
  end

  it "reports a field declared twice" do
    repeated = Class.new(thing) { field :name, :string }

    expect(contract.problems(repeated)).to eq(["declares name twice"])
  end

  it "reports an identity key that is not a field" do
    unfielded = Class.new(thing) { identity_keys :thing_id, :owner_id }

    expect(contract.problems(unfielded)).to eq(["identity key owner_id is not a field"])
  end

  it "reports an identity key declared after its field" do
    late = Class.new do
      extend AggregateFields

      field :thing_id, :uuid
      identity_keys :thing_id
    end

    expect(contract.problems(late)).to eq(["identity key thing_id has a writer"])
  end

  it "reports key_state that drifts from the key fields" do
    drifted = Class.new(thing) { def key_state = super.except(:retired) }

    expect(contract.problems(drifted))
      .to eq(["key_state has name but the key fields are name, retired"])
  end

  it "builds no sample while a subclass's blocking check fails" do
    blocked = Class.new(described_class) do
      def blocking_problems(aggregate) = super + ["#{aggregate} has no table"]

      def sample(aggregate) = raise("built anyway")
    end

    expect(blocked.new.problems(thing))
      .to eq(["no sample for uuid", "ContractFixtures::Thing has no table"])
  end

  it "adds what a subclass finds in the sample" do
    stored = Class.new(described_class) do
      def sample(aggregate) = aggregate.new(**sample_values(aggregate), name: "")

      def sample_problems(aggregate, entity) = entity.name.empty? ? ["#{aggregate} unnamed"] : []
    end

    expect(stored.new(samples: {uuid: -> { "a-uuid" }}).problems(thing))
      .to eq(["ContractFixtures::Thing unnamed"])
  end
end
