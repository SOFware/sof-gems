# Archivable

Soft delete, restore and hard delete for ActiveRecord models.

Archivable is a concern for models with a `deleted_at` column. It adds scopes and predicates
for archived rows, `#restore` to bring one back, and `#exterminate` to delete a record and its
dependents for good. The soft delete itself comes from
[permanent_records](https://github.com/JackDanger/permanent_records), which this gem depends
on and loads: `#destroy` on a model with a `deleted_at` column sets the timestamp instead of
deleting the row.

## Usage

```ruby
class Document < ApplicationRecord
  include Archivable

  has_many :pages, dependent: :destroy
end

document.destroy      # sets deleted_at
document.archived?    # => true, also #soft_deleted?
document.restore      # clears deleted_at and returns the record
document.exterminate  # calls #exterminate on each page, then deletes the document for good

Document.live         # deleted_at is nil
Document.archived     # deleted_at is set
Document.deleted      # deleted_at is set, ignoring any default scope
```

`.deleted` finds archived rows even on a model with `default_scope { live }`, where
`.archived` finds none, and it still filters on `deleted_at` when a model redefines
`archived`.

`#being_soft_deleted?` is true while an unsaved change sets `deleted_at`, so it suits
validations and `before_save` callbacks. Once the change is saved it reads false, so use
`#newly_archived?` in `after_save` callbacks:

```ruby
after_update :revoke_access, if: :newly_archived?
```

Both read false in `before_destroy` and `after_destroy`: `#destroy` saves `deleted_at`
through a fresh copy of the record, and only that copy runs the save callbacks.

To clean up before a hard delete, override `#exterminate` and call `super`. A parent's
`#exterminate` calls each `dependent: :destroy` record's own `#exterminate`.

An app that calls `revive` or `destroy(:force)` directly should keep its own
`gem "permanent_records"` line rather than rely on this gem to bring it in.

## Installation

```ruby
gem "activerecord-archivable"
```

## Releasing

From this directory, `bundle exec rake release` builds the changelog from the
changelog trailers on commits under `activerecord-archivable/`, tags
`activerecord-archivable-v<version>`, and pushes the gem to rubygems.org.
