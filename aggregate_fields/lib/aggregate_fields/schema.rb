# frozen_string_literal: true

require "dry/schema"

module AggregateFields
  module Schema
    def fields_from(aggregate) = @field_source = aggregate

    def field_types(types = nil)
      @field_types = field_types.merge(types).freeze if types
      @field_types || (superclass.respond_to?(:field_types) ? superclass.field_types : {})
    end

    def define_from_source(&block)
      @source_definition = block
    end

    def source_definition
      @source_definition ||
        (superclass.respond_to?(:source_definition) ? superclass.source_definition : nil)
    end

    def definition
      own = super
      return own unless @field_source

      fields = @field_source.fields
      return @with_fields if fields.equal?(@built_from)

      types = field_types
      written = own ? own.types.keys : []
      source = @field_source
      extra = source_definition
      parent = own || superclass.definition
      @with_fields = Dry::Schema::DSL.new(processor_type: self, parent:, **config.to_h) do
        fields.reject { written.include?(it.name) }.each do |field|
          type = types.fetch(field.type, field.type)
          key = field.optional ? optional(field.name) : required(field.name)
          if field.nullable? then key.maybe(type)
          elsif field.collection? then key.value(type)
          else key.filled(type)
          end
        end
        instance_exec(source, written, &extra) if extra
      end
      @built_from = fields
      @with_fields
    end
  end
end
