# AggregateFields

Declare an aggregate's fields once and derive the rest from them.

A class names each attribute once with `field`. Its initializer option, its
writer, its key state, a repository's attribute mapping and a dry-schema
definition all read that one declaration, so they can't drift apart.

## Usage

### Fields

```ruby
class Order
  extend AggregateFields

  identity_keys :order_id

  field :order_id, :string, optional: :schema
  field :status, :string, key: true
  field :shipped_at, :time, optional: true, key: :shipped
  field :lines, :array, default: -> { [] }
  field :note, :string, optional: true, writer: false

  def shipped = !shipped_at.nil?
end

order = Order.new(order_id: "o-1", status: "open")
order.status = "paid"
order.key_state          # => {status: "paid", shipped: false}
Order.fields.map(&:name) # => [:order_id, :status, :shipped_at, :lines, :note]
```

`extend AggregateFields` also extends the class with `Dry::Initializer`, and
each field is an `option`. A field takes:

- a type, which must be a symbol; the schema resolves it (see Schemas).
- `optional: true`: the option defaults to nil, and the schema key is optional
  and allows nil. `optional: :schema` loosens only the schema key; the option
  stays required.
- `default:`: a proc for the option's default. A default doesn't make the
  schema key optional, and an optional field with one doesn't allow nil.
- `key: true`: the field is part of `key_state`. `key: :reader` puts that
  reader in `key_state` in the field's place.
- `writer: false`: no writer.
- `coerce:` and `coder:`: kept on the field for a repository to apply, such as
  a transform on build and load and a column coder. The gem doesn't call them.

`fields` lists `AggregateFields::Field`s in declaration order, a superclass's
first. A field a superclass declares later still reaches its subclasses.

`identity_keys` names the fields that identify the aggregate. Declare them
before their fields: an identity key gets no writer, can't be key state, and
takes only `optional: :schema`. Each class declares its own identity keys;
a subclass doesn't inherit them.

`key_state` is a hash of the key fields, each value through `as_json`, for
telling one version of an aggregate from the next. A class may define its own.

### Methods for every class with fields

The first class in a hierarchy to declare a field includes
`AggregateFields::State`, which defines `key_state`, so that class's methods
and its subclasses' win over it, and it wins over the classes above.
`include_with_fields` adds modules of your own the same way, on the next
`field`, so a base class can keep a placeholder that its classes with fields
replace:

```ruby
module StoredAttributes
  def stored_attributes = self.class.fields.to_h { [it.name, public_send(it.name)] }
end

class Record
  extend AggregateFields

  include_with_fields StoredAttributes

  def stored_attributes = raise(NotImplementedError)
end
```

### Repositories

```ruby
class OrderRepository
  include AggregateFields::Mapping

  def entity_class = Order

  def to_entity(row) = Order.new(**field_values(row))
end
```

The including class defines `entity_class`. `attribute_names` lists the
entity's field names, and the private `field_values(source)` reads each one
from any object that answers to it.

### Schemas

```ruby
class ApplicationSchema < Dry::Schema::Params
  extend AggregateFields::Schema

  field_types time: Dry::Types["params.time"]
end

class OrderSchema < ApplicationSchema
  define { required(:id).filled(:string) }
  fields_from Order
end

OrderSchema.new.call(id: "1", order_id: "o-1", status: "open", lines: [])
```

`fields_from` writes a key for each field: optional when the field is
`optional:`, `maybe` when it is optional with no default, `value` for
`:array` and `:hash`, and `filled` otherwise. `field_types` maps a type symbol
to a dry-types type; it merges down the schema classes, and a symbol it
doesn't name goes to dry-schema as it is. A key the schema's own `define`
writes is left as written.

The fields are read when the schema is first used and again after the
aggregate declares another, so the schema can load before the aggregate.

`define_from_source` writes keys of your own from the aggregate. Its block
runs inside the definition with the aggregate and the keys `define` wrote:

```ruby
class ApplicationSchema < Dry::Schema::Params
  extend AggregateFields::Schema

  define_from_source do |source, written|
    (source.list_names - written).each { required(it).value(:array) }
  end
end
```

`AggregateFields::Schema` builds on dry-schema's `definition` reader, which
dry-schema marks private API, so the gem allows only the dry-schema versions
its specs pass on, 1.14 through 1.17.

### Checking every aggregate

`aggregate_fields/contract` lists what's wrong with an aggregate's fields:

- a field declared twice
- an identity key that isn't a field, or that has a writer
- a field type with no sample to build the aggregate from
- `key_state` keys that differ from the key fields

It builds each aggregate from its fields' defaults and a sample for each
type. `:string`, `:integer`, `:bool`, `:date` and `:time` have samples;
`samples:` adds or replaces them. In a subclass, `sample` passes options that aren't
fields, `blocking_problems` adds checks that must pass before the aggregate is
built, and `sample_problems` adds checks of your own on the built aggregate.
`aggregates` lists the named classes with fields, so load them first:

```ruby
require "aggregate_fields/contract"

class FieldContract < AggregateFields::Contract
  def sample(aggregate) = aggregate.new(id: SecureRandom.uuid, **sample_values(aggregate))

  def sample_problems(aggregate, entity)
    result = aggregate.schema.new.call(entity.to_h)
    result.success? ? [] : ["#{aggregate.name}'s schema rejects #{result.errors.to_h}"]
  end
end

RSpec.describe "aggregate fields" do
  contract = FieldContract.new(samples: {uuid: -> { SecureRandom.uuid }})
  Rails.application.eager_load!

  contract.aggregates.each do |aggregate|
    it "#{aggregate.name} keeps the field contract" do
      expect(contract.problems(aggregate)).to eq([])
    end
  end
end
```

## Installation

```ruby
gem "aggregate_fields"
```

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `aggregate_fields`. It builds the changelog from the changelog trailers
on commits under `aggregate_fields/`, tags `aggregate_fields-v<version>`, and
publishes the gem to rubygems.org.
