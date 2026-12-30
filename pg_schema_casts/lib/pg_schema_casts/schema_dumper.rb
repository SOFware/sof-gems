# frozen_string_literal: true

module PgSchemaCasts
  module SchemaDumper
    SQL_STRING = /'(?:[^']|'')*'/
    QUOTED_SQL = /#{SQL_STRING}|"(?:[^"]|"")*"/
    VARCHAR_LITERAL = /(?:#{SQL_STRING}|NULL)::character varying/
    VARCHAR_ARRAY = /\bARRAY\[(#{VARCHAR_LITERAL}(?:, #{VARCHAR_LITERAL})*)\]/
    CHECK_ARRAY_CAST = /#{VARCHAR_ARRAY}::text\[\]|#{QUOTED_SQL}/
    INDEX_ARRAY_CAST = /\(#{VARCHAR_ARRAY}\)::text\[\]|#{QUOTED_SQL}/

    private

    def check_parts(check)
      parts = super
      expression =
        normalize_array_cast(check.expression, CHECK_ARRAY_CAST) { |literal| "#{literal}::text" }
      parts[0] = expression.inspect
      parts
    end

    def index_parts(index)
      parts = super
      return parts unless index.where

      predicate =
        normalize_array_cast(index.where, INDEX_ARRAY_CAST) { |literal| "(#{literal})::text" }
      original_where = "where: #{index.where.inspect}"
      parts.map { |part| (part == original_where) ? "where: #{predicate.inspect}" : part }
    end

    def normalize_array_cast(expression, pattern, &cast_literal)
      expression.gsub(pattern) do |token|
        literals = Regexp.last_match(1)
        literals ? "ARRAY[#{literals.gsub(VARCHAR_LITERAL, &cast_literal)}]" : token
      end
    end
  end
end
