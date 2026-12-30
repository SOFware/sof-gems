# frozen_string_literal: true

require "active_support"
require_relative "searchable_fields/version"

module SearchableFields
  module Macro
    def searchable_fields(fields)
      fields = Array(fields)
      scope :search, ->(term) do
        term.blank? ? all : where(SearchableFields.matching(klass, fields, term))
      end
    end
  end

  def self.matching(model, fields, term)
    pattern = "%#{model.sanitize_sql_like(term.to_s)}%"

    fields.map do |field|
      text = Arel::Nodes::NamedFunction.new("CAST", [model.arel_table[field].as("TEXT")])
      text.matches(pattern, "\\")
    end.inject(:or)
  end
end

ActiveSupport.on_load(:active_record) { extend SearchableFields::Macro }
