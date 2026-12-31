# frozen_string_literal: true

require "active_support"
require "active_support/concern"
require "active_support/core_ext/class/attribute"
require_relative "requires_feature/version"

module RequiresFeature
  extend ActiveSupport::Concern

  RESPONSES = %i[redirect not_found redirect_back redirect_with_notice].freeze
  NOT_AUTHORIZED_PAGE_MESSAGE = "You are not authorized to access this page."

  Declaration = Data.define(:flag, :otherwise, :callback)

  included do
    class_attribute :feature_requirements, default: [].freeze, instance_writer: false
  end

  class_methods do
    def requires_feature(flag, otherwise: :redirect, **callback_options)
      unless RESPONSES.include?(otherwise)
        raise ArgumentError, "otherwise: #{otherwise.inspect} is not one of " \
          "#{RESPONSES.map(&:inspect).join(", ")}"
      end

      requirement = Declaration.new(flag:, otherwise:, callback: :"require_#{flag}_feature")
      if feature_requirements.any? { |declared| declared.callback == requirement.callback }
        raise ArgumentError, "#{self} already requires #{flag.inspect}"
      end
      self.feature_requirements += [requirement]

      define_method(requirement.callback) { enforce_feature_requirement(requirement) }
      private requirement.callback
      before_action requirement.callback, **callback_options
    end
  end

  private

  def feature_enabled?(flag)
    return super if defined?(super)

    raise NotImplementedError, "#{self.class} must define feature_enabled?(flag)"
  end

  def feature_redirect_location = defined?(super) ? super : root_path

  def enforce_feature_requirement(requirement)
    return if feature_enabled?(requirement.flag)

    case requirement.otherwise
    when :redirect then redirect_to feature_redirect_location
    when :not_found then head :not_found
    when :redirect_back then redirect_back(fallback_location: feature_redirect_location)
    when :redirect_with_notice
      flash[:notice] = NOT_AUTHORIZED_PAGE_MESSAGE
      redirect_to feature_redirect_location
    end
  end
end
