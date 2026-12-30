# ActiveAdminRepositories

Register a repository of plain-Ruby entities with ActiveAdmin.

ActiveAdmin expects to register an ActiveRecord model. An app that reads its
rows through a repository, mapping each one to an entity that isn't a model,
can register the repository instead: filters, sorting, pagination and Ransack
search run against the table, and the index and show pages get entities.

## Usage

Extend the repository class with the adapter, name the model whose table it
reads with `record_class`, and map a row to an entity with `#to_entity`:

```ruby
class ArticleRecord < ApplicationRecord
  self.table_name = "articles"

  def self.ransackable_attributes(_auth_object = nil) = %w[id title status created_at]
  def self.ransackable_associations(_auth_object = nil) = []
end

Article = Data.define(:id, :title, :status) do
  def to_param = id.to_s
end

class ArticleRepository
  extend ActiveAdminRepositories::Adapter

  private_class_method def self.record_class = ArticleRecord

  def attribute_names = %w[title status]

  def to_entity(record) = Article.new(id: record.id, title: record.title, status: record.status)
end
```

```ruby
ActiveAdmin.register ArticleRepository, as: "Article" do
  actions :index, :show
  config.comments = false

  filter :title
  filter :status
  filter :created_at

  index do
    id_column
    column :title
    column :status
  end
end
```

`record_class` may be private, so the repository's public surface stays its own.
The adapter calls `new` with no arguments once per repository class, and that
instance's `#to_entity` maps every row.

ActiveAdmin links to an entity through its `to_param`, and its comments look up
the entity's class as a model, so the entity defines `to_param` and the
registration turns comments off.

The repository class then answers what ActiveAdmin asks of a model:

- `.all`, `.where`, `.none`, `.find` and `.find_by` return entities, the lists as
  an `ActiveAdminRepositories::EntityRelation`;
- the record class's columns, enums, associations, primary key and attribute names;
- any other class method the record class answers, such as `ransack`, `reorder`,
  `page` and `count`, runs on `.all`.

An `EntityRelation` wraps an `ActiveRecord::Relation`. A query that returns a
relation comes back wrapped, iterating it yields entities, and `count`, `sum`,
`minimum`, `maximum`, `pluck`, `pick` and pagination metadata come from the
database without mapping a row. `ransack(...).result` is an `EntityRelation`
too. Build one yourself to return entities from a repository's own queries:

```ruby
ActiveAdminRepositories::EntityRelation.new(ArticleRecord.where(status: 1), ->(record) { ... })
```

### Ransack allowlist

Ransack searches the record class, so the record class's `ransackable_attributes`
decides what ActiveAdmin can filter on; the repository's list does not narrow it.
The repository's own `.ransackable_attributes` lists the attributes its instance
names in `#attribute_names`, plus `ransackable_columns`, kept to the columns the
table has. `ransackable_columns` defaults to the primary key, `created_at` and
`updated_at`; define it on the repository to change that:

```ruby
def self.ransackable_columns = %w[id version created_at updated_at]
```

A repository whose instance names no attributes uses the record class's list.

## Installation

```ruby
gem "activeadmin-repositories"
```

It depends on activerecord and ransack, which ActiveAdmin brings in already.

## Releasing

Run the [Release workflow](https://github.com/SOFware/sof-gems/actions/workflows/release.yml)
with `activeadmin-repositories`. It builds the changelog from the changelog
trailers on commits under `activeadmin-repositories/`, tags
`activeadmin-repositories-v<version>`, and publishes the gem to rubygems.org.
