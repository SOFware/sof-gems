# frozen_string_literal: true

require "active_support"
require "active_support/core_ext/enumerable"
require "active_support/core_ext/object/json"
require "dry/initializer"
require_relative "aggregate_fields/version"
require_relative "aggregate_fields/field"
require_relative "aggregate_fields/state"
require_relative "aggregate_fields/mapping"
require_relative "aggregate_fields/schema"

module AggregateFields
  def self.extended(base) = base.extend(Dry::Initializer)

  def field(name, type, key: false, optional: false, default: nil, coerce: nil, coder: nil,
    writer: true)
    refuse_field(name, type, key:, optional:)

    include(*field_modules, State)

    (@own_fields ||= []) << Field.new(name:, type:, key:, optional:, default:, coerce:, coder:)
    forget_fields
    default ||= -> {} if optional == true
    default ? option(name, default:) : option(name)
    attr_writer name if writer && !identity_key?(name)
  end

  def fields
    @fields ||= begin
      inherited = superclass.respond_to?(:fields) ? superclass.fields : []
      (inherited + (@own_fields || [])).freeze
    end
  end

  def identity_keys(*keys)
    return @identity_keys if keys.empty?
    @identity_keys = keys.map(&:to_sym).freeze
  end

  def include_with_fields(*modules) = (@field_modules ||= []).concat(modules)

  def field_modules
    inherited = superclass.respond_to?(:field_modules) ? superclass.field_modules : []
    inherited + (@field_modules || [])
  end

  protected

  def forget_fields
    @fields = nil
    subclasses.each { it.forget_fields }
  end

  private

  def identity_key?(name) = Array(identity_keys).include?(name)

  def refuse_field(name, type, key:, optional:)
    problem =
      if !type.is_a?(Symbol) then "#{name} needs a type symbol"
      elsif !identity_key?(name) then nil
      elsif key then "identity key #{name} cannot be key state"
      elsif optional == true then "identity key #{name} takes optional: :schema only"
      end
    raise ArgumentError, "#{self.name}: #{problem}" if problem
  end
end
