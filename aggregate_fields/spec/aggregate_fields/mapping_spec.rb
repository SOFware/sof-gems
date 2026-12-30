# frozen_string_literal: true

RSpec.describe AggregateFields::Mapping do
  let(:repository_class) do
    Class.new do
      include AggregateFields::Mapping

      attr_reader :entity_class

      def initialize(entity_class) = @entity_class = entity_class

      def attributes_of(source) = field_values(source)
    end
  end

  let(:entity_class) do
    Class.new do
      extend AggregateFields

      field :name, :string
      field :note, :string, optional: true
    end
  end

  it "names the entity's fields as its attributes" do
    expect(repository_class.new(entity_class).attribute_names).to eq(%i[name note])
  end

  it "reads each field from any source that answers to its name" do
    row = Data.define(:name, :note, :extra).new(name: "Alpha", note: nil, extra: 1)

    expect(repository_class.new(entity_class).attributes_of(row)).to eq(name: "Alpha", note: nil)
  end

  it "has no attributes for an entity without fields" do
    expect(repository_class.new(Class.new).attribute_names).to eq([])
  end
end
