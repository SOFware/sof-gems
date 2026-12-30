# frozen_string_literal: true

require "csv"
require_relative "csv_safe/version"

module CsvSafe
  FORMULA_TRIGGERS = /\A[=+\-@\t\r]/

  module_function

  def sanitize(value)
    return value unless value.is_a?(String) && value.match?(FORMULA_TRIGGERS)
    "'#{value}"
  end

  def row(values)
    values.map { |value| sanitize(value) }
  end

  def generate_line(values, **options)
    CSV.generate_line(row(values), **options)
  end
end
