# frozen_string_literal: true

module ActiveAdminRepositories
  class EntitySearch
    def initialize(search, mapper)
      @search = search
      @mapper = mapper
    end

    attr_reader :search, :mapper

    def result(*args, **kwargs)
      EntityRelation.new(@search.result(*args, **kwargs), @mapper)
    end

    # ActiveAdmin's active-filters sidebar reads @scope_args off the search.
    def instance_variable_get(name)
      if instance_variables.include?(name.to_sym)
        super
      else
        @search.instance_variable_get(name)
      end
    end

    def respond_to_missing?(method, include_private = false)
      @search.respond_to?(method, include_private) || super
    end

    # Ungated: before 6.0, Ransack::Search answers `conditions` and attribute readers through
    # its own method_missing without a matching respond_to_missing?.
    def method_missing(method, *args, **kwargs, &block)
      @search.public_send(method, *args, **kwargs, &block)
    end
  end
end
