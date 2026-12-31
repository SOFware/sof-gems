# frozen_string_literal: true

require "active_support"
require_relative "alphabetizable/version"

module Alphabetizable
  module Macro
    def alphabetizable(order_by: "name")
      columns = Array(order_by).map(&:to_s)
      lowered = columns.reject { |column| column == "id" || column.end_with?("_id") }

      scope :alphabetized, -> {
        select(
          arel_table[Arel.star],
          *lowered.map { |column| arel_table[column].lower.as("lower_#{column}") }
        ).order(
          *columns.map do |column|
            lowered.include?(column) ? arel_table[column].lower.asc : arel_table[column].asc
          end
        )
      }
    end
  end
end

ActiveSupport.on_load(:active_record) { extend Alphabetizable::Macro }
