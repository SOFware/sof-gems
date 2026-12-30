# frozen_string_literal: true

require "active_support"
require "active_support/concern"
require "active_support/core_ext/date_time/calculations"
require "active_support/core_ext/string/conversions"
require_relative "filterable/version"

module Filterable
  extend ActiveSupport::Concern

  included do
    generate_relation_method(:filter)
  end

  class_methods do
    def filter(criteria = nil, &block)
      return all.to_a.filter(&block) if block
      return all if criteria.blank?

      criteria.inject(all) do |relation, (column, values)|
        (values.nil? ? [nil] : Array(values))
          .map { |value| relation.where(Filterable.condition(self, column, value)) }
          .inject(:or) || relation.none
      end
    end
  end

  module Macro
    def filterable
      include Filterable
    end
  end

  def self.condition(model, column, value)
    type = column_type(model, column)
    return {column => nil} if value.nil?

    attribute = model.arel_table[column]
    case type
    when :string, :text
      attribute.matches(model.sanitize_sql_like(value.to_s), "\\")
    when :datetime
      Arel::Nodes::NamedFunction.new("DATE", [attribute]).eq(day_of(value))
    else
      {column => value}
    end
  end

  def self.column_type(model, column)
    model.columns_hash.fetch(column.to_s) do
      raise ArgumentError, "#{model.name} has no #{column} column"
    end.type
  end

  def self.day_of(value)
    time = value.to_datetime
    time = (ActiveRecord.default_timezone == :utc) ? time.utc : time.localtime
    time.to_date
  end
  private_class_method :column_type, :day_of
end

ActiveSupport.on_load(:active_record) { extend Filterable::Macro }
