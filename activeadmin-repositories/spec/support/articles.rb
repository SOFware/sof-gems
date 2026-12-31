# frozen_string_literal: true

class ArticleRecord < ActiveRecord::Base
  self.table_name = "articles"

  enum :status, {draft: 0, published: 1}

  def self.ransackable_attributes(_auth_object = nil) = column_names
  def self.ransackable_associations(_auth_object = nil) = []
end

class TagRecord < ActiveRecord::Base
  self.table_name = "tags"

  def self.ransackable_attributes(_auth_object = nil) = %w[label]
  def self.ransackable_associations(_auth_object = nil) = []
end

Article = Data.define(:id, :title, :status)
Tag = Data.define(:id, :label)

class ArticleRepository
  extend ActiveAdminRepositories::Adapter

  private_class_method def self.record_class = ArticleRecord

  def attribute_names = %i[title status]

  def to_entity(record) = Article.new(id: record.id, title: record.title, status: record.status)
end

class TagRepository
  extend ActiveAdminRepositories::Adapter

  def self.record_class = TagRecord

  def to_entity(record) = Tag.new(id: record.id, label: record.label)
end

class UnboundRepository
  extend ActiveAdminRepositories::Adapter
end
