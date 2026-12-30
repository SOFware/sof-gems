# frozen_string_literal: true

require "date"
require "aggregate_fields"

module AggregateFields
  class Contract
    SAMPLES = {
      string: -> { "sample" },
      integer: -> { 1 },
      bool: -> { true },
      date: -> { Date.new(2026, 1, 2) },
      time: -> { Time.utc(2026, 1, 2, 12) }
    }.freeze

    attr_reader :samples

    def initialize(samples: {})
      @samples = SAMPLES.merge(samples).freeze
    end

    def aggregates
      ObjectSpace.each_object(Class)
        .select { it.singleton_class.include?(AggregateFields) && it.name && it.fields.any? }
        .sort_by(&:name)
    end

    def problems(aggregate)
      problems = declaration_problems(aggregate)
      blocking = blocking_problems(aggregate)
      return problems + blocking if blocking.any?

      entity = sample(aggregate)
      problems + key_state_problems(entity) + sample_problems(aggregate, entity)
    end

    def declaration_problems(aggregate)
      names = aggregate.fields.map(&:name)
      identity = Array(aggregate.identity_keys)
      repeated = names.tally.select { |_, count| count > 1 }.keys
      undeclared = identity - names
      writable = identity.select { aggregate.method_defined?(:"#{it}=") }

      problems = []
      problems << "declares #{repeated.join(", ")} twice" if repeated.any?
      problems << "identity key #{undeclared.join(", ")} is not a field" if undeclared.any?
      problems << "identity key #{writable.join(", ")} has a writer" if writable.any?
      problems
    end

    def blocking_problems(aggregate)
      unsampled = aggregate.fields.reject(&:default).map(&:type).uniq - samples.keys
      unsampled.any? ? ["no sample for #{unsampled.join(", ")}"] : []
    end

    def sample(aggregate) = aggregate.new(**sample_values(aggregate))

    def sample_values(aggregate)
      aggregate.fields.to_h { [it.name, (it.default || samples.fetch(it.type)).call] }
    end

    def sample_problems(aggregate, entity) = []

    private

    def key_state_problems(entity)
      declared = entity.class.fields.select(&:key?).map(&:key_name)
      return [] if declared.empty?

      actual = entity.key_state.keys
      return [] if actual == declared

      ["key_state has #{actual.join(", ")} but the key fields are #{declared.join(", ")}"]
    end
  end
end
