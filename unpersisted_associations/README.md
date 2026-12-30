# UnpersistedAssociations

Let has_one readers answer on unsaved records.

Rails returns nil from a `has_one :through` reader on an unsaved record, even when the
through record and its target are already in memory
([rails/rails#33155](https://github.com/rails/rails/issues/33155)). A model that extends
UnpersistedAssociations walks the association in memory instead. Any other `has_one` reader
that comes back nil reads the instance variable named by its `as:` option, or else by the
association. A reader that finds a record keeps Rails' answer.

## Usage

Extend the model, or its base class, before its `has_one` declarations:

```ruby
class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class
  extend UnpersistedAssociations
end

class Employee < ApplicationRecord
  belongs_to :department
  has_one :company, through: :department
end

company = Company.new
Employee.new(department: Department.new(company:)).company # => company
```

Each patched reader lives in a module prepended to the model and named after the
association, such as `Employee::UnpersistedHasOneCompany`. To patch readers only in your
test suite, extend under `if Rails.env.test?`.

## Installation

```ruby
source "https://rubygems.pkg.github.com/sofware" do
  gem "unpersisted_associations"
end
```

## Releasing

`bundle exec rake release` finalizes the changelog from the commits' changelog
trailers, tags the version, and the tag publishes the gem to GitHub Packages.
