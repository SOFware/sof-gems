# frozen_string_literal: true

require "active_support"
require_relative "stripped_attrs/version"

module StrippedAttrs
  module Macro
    def stripped_attrs(attrs)
      raise ArgumentError, "#{name} is abstract; call stripped_attrs on its subclasses" if abstract_class?

      unless const_defined?(:AttributeStripper, false)
        include const_set(:AttributeStripper, Module.new)
      end

      Array(attrs).each do |attr|
        self::AttributeStripper.define_method(:"#{attr}=") do |value|
          super(value.is_a?(String) ? value.strip : value)
        end
      end
    end
  end
end

ActiveSupport.on_load(:active_record) { extend StrippedAttrs::Macro }
