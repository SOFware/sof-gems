# frozen_string_literal: true

module AggregateFields
  module Mapping
    def attribute_names = field_names

    private

    def field_names
      @field_names ||= entity_class.respond_to?(:fields) ? entity_class.fields.map(&:name) : []
    end

    def field_values(source) = field_names.index_with { source.public_send(it) }
  end
end
