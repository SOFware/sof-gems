# frozen_string_literal: true

module ActiveAdminRepositories
  class EntityRelation
    include Enumerable

    def initialize(relation, mapper)
      @relation = relation
      @mapper = mapper
    end

    attr_reader :relation, :mapper

    def each
      return to_enum(:each) unless block_given?
      @relation.each { |record| yield @mapper.call(record) }
      self
    end

    def to_a
      @relation.to_a.map { |record| @mapper.call(record) }
    end
    alias_method :to_ary, :to_a

    def count(*args, **kwargs, &block)
      block ? super : @relation.count(*args, **kwargs)
    end

    def sum(*args, &block)
      block ? super : @relation.sum(*args)
    end

    def minimum(column) = @relation.minimum(column)

    def maximum(column) = @relation.maximum(column)

    def pluck(*columns) = @relation.pluck(*columns)

    def pick(*columns) = @relation.pick(*columns)

    def find(*ids, &block)
      return each.find(&block) if block

      result = @relation.find(*ids)
      result.is_a?(Array) ? result.map { |record| @mapper.call(record) } : @mapper.call(result)
    end

    def find_by(*args, **kwargs)
      record = @relation.find_by(*args, **kwargs)
      record && @mapper.call(record)
    end

    def first(*args)
      materialize(@relation.first(*args))
    end

    def last(*args)
      materialize(@relation.last(*args))
    end

    def take(*args)
      materialize(@relation.take(*args))
    end

    def select(*args, &block)
      block ? to_a.select(&block) : wrap(@relation.select(*args))
    end

    def ransack(*args, **kwargs)
      EntitySearch.new(@relation.ransack(*args, **kwargs), @mapper)
    end

    def respond_to_missing?(method, include_private = false)
      @relation.respond_to?(method, include_private) || super
    end

    def method_missing(method, *args, **kwargs, &block)
      return super unless @relation.respond_to?(method)

      wrap(@relation.public_send(method, *args, **kwargs, &block))
    end

    private

    def materialize(result)
      return result.map { |record| @mapper.call(record) } if result.is_a?(Array)
      result && @mapper.call(result)
    end

    def wrap(result)
      result.is_a?(ActiveRecord::Relation) ? self.class.new(result, @mapper) : result
    end
  end
end
