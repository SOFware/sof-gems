# frozen_string_literal: true

module AggregateFields
  Field = Data.define(:name, :type, :key, :optional, :default, :coerce, :coder) do
    def key? = !!key

    def key_name = (key == true) ? name : key

    def nullable? = optional && !default

    def collection? = %i[array hash].include?(type)
  end
end
