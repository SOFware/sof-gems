# frozen_string_literal: true

RSpec.describe AggregateFields do
  let(:aggregate_class) do
    Class.new do
      extend AggregateFields

      identity_keys :thing_id

      field :thing_id, :string, optional: :schema
      field :name, :string, key: true
      field :ended_at, :time, optional: true, key: :ended
      field :seen_at, :time, optional: true, key: true
      field :note, :string, optional: true

      def ended = !ended_at.nil?
    end
  end

  let(:seen_at) { Time.utc(2026, 3, 1, 12) }
  let(:aggregate) { aggregate_class.new(thing_id: "t-1", name: "Alpha", seen_at:) }

  it "lists the fields in declaration order" do
    expect(aggregate_class.fields.map(&:name)).to eq(%i[thing_id name ended_at seen_at note])
  end

  it "requires a field that is not optional" do
    expect { aggregate_class.new(thing_id: "t-1") }.to raise_error(KeyError, /name/)
  end

  it "requires an identity key even when its schema line is optional" do
    expect { aggregate_class.new(name: "Alpha") }.to raise_error(KeyError, /thing_id/)
  end

  it "defaults an optional field to nil" do
    expect(aggregate).to have_attributes(ended_at: nil, note: nil)
  end

  it "writes every field but the identity key" do
    aggregate.note = "changed"

    expect(aggregate.note).to eq("changed")
    expect(aggregate).not_to respond_to(:thing_id=)
  end

  it "builds key_state from the key fields as JSON, a named reader standing in for its field" do
    expect(aggregate.key_state).to eq(name: "Alpha", ended: false, seen_at: seen_at.as_json)
  end

  it "leaves key_state to a class that defines its own" do
    own = Class.new(aggregate_class) { def key_state = {name:} }

    expect(own.new(thing_id: "t-1", name: "Alpha").key_state).to eq(name: "Alpha")
  end

  it "keeps a parent's own key_state for a subclass that declares more fields" do
    own = Class.new(aggregate_class) { def key_state = {name:} }
    child = Class.new(own) { field :rank, :string, key: true }

    expect(child.new(thing_id: "t-1", name: "Alpha", rank: "1").key_state).to eq(name: "Alpha")
  end

  it "adds a subclass's fields after the inherited ones" do
    child = Class.new(aggregate_class) { field :rank, :string, optional: true, key: true }

    expect(child.fields.map(&:name)).to eq(%i[thing_id name ended_at seen_at note rank])
    expect(aggregate_class.fields.map(&:name)).not_to include(:rank)
  end

  it "shows a subclass a field its parent declares after the subclass read its own" do
    child = Class.new(aggregate_class)
    child.fields
    aggregate_class.field :rank, :string, optional: true

    expect(child.fields.map(&:name)).to eq(%i[thing_id name ended_at seen_at note rank])
  end

  it "returns the same frozen list until a field is declared" do
    expect(aggregate_class.fields).to be_frozen.and equal(aggregate_class.fields)
  end

  it "declares no identity keys until told" do
    expect(Class.new { extend AggregateFields }.identity_keys).to be_nil
  end

  it "refuses an identity key as key state" do
    declaration = -> do
      Class.new do
        extend AggregateFields

        identity_keys :thing_id

        field :thing_id, :string, key: true
      end
    end

    expect(&declaration).to raise_error(ArgumentError, /identity key thing_id cannot be key state/)
  end

  it "refuses optional: true on an identity key" do
    declaration = -> do
      Class.new do
        extend AggregateFields

        identity_keys :thing_id

        field :thing_id, :string, optional: true
      end
    end

    expect(&declaration)
      .to raise_error(ArgumentError, /identity key thing_id takes optional: :schema only/)
  end

  it "refuses a type that is not a symbol" do
    declaration = -> { Class.new { extend AggregateFields }.field :thing_id, String }

    expect(&declaration).to raise_error(ArgumentError, /thing_id needs a type symbol/)
  end

  it "gives a field no writer when told not to" do
    writerless = Class.new do
      extend AggregateFields

      field :name, :string, writer: false
      field :note, :string
    end

    expect(writerless.instance_methods).to include(:note=)
    expect(writerless.instance_methods).not_to include(:name=)
  end

  it "defaults the option of a field with a default" do
    defaulted = Class.new do
      extend AggregateFields

      field :mode, :string, default: -> { "ignoring" }
      field :entries, :array, optional: true, default: -> { [] }
    end

    expect(defaulted.new).to have_attributes(mode: "ignoring", entries: [])
  end

  describe ".include_with_fields" do
    let(:projected) do
      Module.new do
        def summary = self.class.fields.to_h { [it.name, public_send(it.name)] }
      end
    end

    let(:base) do
      mod = projected
      Class.new do
        extend AggregateFields

        include_with_fields mod

        def summary = raise(NotImplementedError)
      end
    end

    it "gives a class that declares a field the module's methods over the base's" do
      declaring = Class.new(base) { field :name, :string }

      expect(declaring.new(name: "Alpha").summary).to eq(name: "Alpha")
    end

    it "leaves a class with no fields to the base's methods" do
      expect { Class.new(base).new.summary }.to raise_error(NotImplementedError)
    end

    it "leaves the declaring class's own methods in front of the module" do
      declaring = Class.new(base) do
        field :name, :string

        def summary = "own"
      end

      expect(declaring.new(name: "Alpha").summary).to eq("own")
    end
  end
end
