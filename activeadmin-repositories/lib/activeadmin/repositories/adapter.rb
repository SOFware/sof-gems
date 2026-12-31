# frozen_string_literal: true

module ActiveAdminRepositories
  module Adapter
    def self.extended(base)
      base.extend ActiveModel::Naming
    end

    delegate :primary_key, :defined_enums, :reflect_on_association, :reflect_on_all_associations,
      :reflections, :columns, :columns_hash, :content_columns, :column_for_attribute,
      :human_attribute_name, :i18n_scope, :connection, :ransackable_associations,
      :ransackable_scopes, to: :_records

    def base_class = self

    def inheritance_column = "type"

    def ransackable_columns = [*primary_key, "created_at", "updated_at"]

    def ransackable_attributes(_auth_object = nil)
      @ransackable_attributes ||=
        if (names = _entity_attribute_names).any?
          ((names + ransackable_columns.map(&:to_s)) & _records.column_names).freeze
        else
          _records.ransackable_attributes.freeze
        end
    end

    def ransackable_attributes_for_serialization(_auth_object = nil) = ransackable_attributes

    def all = _entities(_records.all)

    def where(*args, **kwargs) = _entities(_records.where(*args, **kwargs))

    def none = _entities(_records.none)

    def find(*ids) = all.find(*ids)

    def find_by(*args, **kwargs)
      record = _records.find_by(*args, **kwargs)
      record && _load_entity(record)
    end

    def respond_to_missing?(method, include_private = false)
      record_class&.respond_to?(method) || super
    end

    def method_missing(method, *args, **kwargs, &block)
      return super unless record_class&.respond_to?(method)

      all.public_send(method, *args, **kwargs, &block)
    end

    private

    def record_class = nil

    def _records
      record_class or
        raise NotImplementedError, "#{name} must define .record_class, the model it reads"
    end

    def _entities(relation) = EntityRelation.new(relation, method(:_load_entity))

    def _load_entity(record) = _repository.to_entity(record)

    def _entity_attribute_names = Array(_repository.try(:attribute_names)).map(&:to_s)

    def _repository = @_repository ||= new
  end
end
