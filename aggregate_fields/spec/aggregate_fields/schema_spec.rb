# frozen_string_literal: true

RSpec.describe AggregateFields::Schema do
  let(:types) { Dry.Types() }

  let(:base) do
    code = types::Strict::String.constructor { it.to_s.strip }
    Class.new(Dry::Schema::Params) do
      extend AggregateFields::Schema

      field_types code:
    end
  end

  let(:aggregate_class) do
    Class.new do
      extend AggregateFields

      field :thing_id, :string
      field :owner_id, :string, optional: :schema
      field :code, :code
      field :note, :string, optional: true
    end
  end

  let(:schema) do
    source = aggregate_class
    Class.new(base) do
      define { required(:root).filled(:bool) }
      fields_from source
    end
  end

  let(:valid) { {root: true, thing_id: "t-1", code: 1234} }

  it "accepts its own keys and the fields, coercing through a registered type" do
    result = schema.new.call(valid.merge(note: nil))

    expect(result).to be_success
    expect(result.to_h).to include(code: "1234", note: nil)
  end

  it "requires a field that is not optional" do
    expect(schema.new.call(valid.except(:thing_id)).errors.to_h).to eq(thing_id: ["is missing"])
  end

  it "keeps its own required keys" do
    expect(schema.new.call(valid.except(:root)).errors.to_h).to eq(root: ["is missing"])
  end

  it "resolves a type symbol through the base's field_types" do
    expect(schema.new.call(valid.merge(code: nil)).errors.to_h).to have_key(:code)
  end

  it "adds a subclass's field_types to the inherited ones" do
    child = Class.new(base) { field_types rank: :integer }

    expect(child.field_types.keys).to eq(%i[code rank])
    expect(base.field_types.keys).to eq(%i[code])
  end

  it "leaves a schema-optional field out of the required keys" do
    expect(schema.new.call({}).errors.to_h.keys).to eq(%i[root thing_id code])
  end

  it "carries the fields on the class's definition" do
    expect(schema.definition.types.keys).to eq(%i[root thing_id owner_id code note])
  end

  it "hands the fields to a subclass that defines more keys" do
    child = Class.new(schema) { define { required(:rank).filled(:string) } }

    expect(child.new.call(valid).errors.to_h).to eq(rank: ["is missing"])
  end

  context "with defaults and collections" do
    let(:schema) do
      source = Class.new do
        extend AggregateFields

        field :mode, :string, default: -> { "ignoring" }
        field :tags, :array
        field :entries, :array, optional: true, default: -> { [] }
      end
      Class.new(base) { fields_from source }
    end

    it "still requires a field whose option has a default" do
      expect(schema.new.call(tags: []).errors.to_h).to eq(mode: ["is missing"])
    end

    it "accepts an empty collection" do
      expect(schema.new.call(mode: "enforcing", tags: [], entries: [])).to be_success
    end

    it "rejects nil for an optional field that has a default" do
      result = schema.new.call(mode: "enforcing", tags: [], entries: nil)

      expect(result.errors.to_h).to eq(entries: ["must be an array"])
    end
  end

  it "leaves a key the schema wrote itself as written" do
    source = Class.new do
      extend AggregateFields

      field :note, :string
    end
    schema = Class.new(base) do
      define { optional(:note).maybe(:string) }
      fields_from source
    end

    expect(schema.new.call({})).to be_success
  end

  describe ".define_from_source" do
    let(:source) do
      Class.new do
        extend AggregateFields

        field :note, :string

        def self.lists = %i[tags parts]
      end
    end

    let(:listing_base) do
      Class.new(base) do
        define_from_source do |source, written|
          (source.lists - written).each { required(it).value(:array) }
        end
      end
    end

    it "adds the keys its block defines from the source, beside the fields" do
      aggregate = source
      schema = Class.new(listing_base) { fields_from aggregate }

      expect(schema.new.call({}).errors.to_h)
        .to eq(note: ["is missing"], tags: ["is missing"], parts: ["is missing"])
    end

    it "hands the block the keys the schema wrote itself" do
      aggregate = source
      schema = Class.new(listing_base) do
        define { optional(:tags).value(:array) }
        fields_from aggregate
      end

      expect(schema.new.call({}).errors.to_h).to eq(note: ["is missing"], parts: ["is missing"])
    end
  end

  it "reads fields declared after the schema named the aggregate" do
    late = Class.new { extend AggregateFields }
    schema = Class.new(base) { fields_from late }
    late.field :note, :string

    expect(schema.new.call({}).errors.to_h).to eq(note: ["is missing"])
  end

  it "gives a read that arrives mid-build a finished definition" do
    unbuilt = schema
    read_mid_build = :unread
    allow(Dry::Schema::DSL).to receive(:new).and_wrap_original do |build, **options, &block|
      if read_mid_build == :unread
        read_mid_build = :reading
        read_mid_build = unbuilt.definition
      end
      build.call(**options, &block)
    end

    unbuilt.definition

    expect(read_mid_build).to be_a(Dry::Schema::DSL)
  end

  it "reads a field declared after the schema's first use" do
    late = Class.new do
      extend AggregateFields

      field :note, :string
    end
    schema = Class.new(base) { fields_from late }
    schema.new.call({})
    late.field :rank, :string

    expect(schema.new.call({}).errors.to_h).to eq(note: ["is missing"], rank: ["is missing"])
  end
end
