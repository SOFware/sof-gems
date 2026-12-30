# frozen_string_literal: true

require "active_support"
require "pg_search"
require_relative "search_method/version"

module SearchMethod
  module Macro
    def search_method(name = :search, against:, associated_against: {},
      opts: %i[prefix negation], **options)
      include PgSearch::Model

      fields = SearchMethod.field_names(against, associated_against)
      list = :"#{name}_fields"
      define_singleton_method(list) { fields }
      define_method(list) { self.class.public_send(list) }
      define_singleton_method(:"#{name}_placeholder") { fields.join(", ") }

      options[:using] ||= {tsearch: opts.to_h { |option| [option, true] }}
      pg_search_scope(name, against:, associated_against:, **options)
    end
  end

  def self.field_names(against, associated_against)
    label = ->(attribute) { attribute.to_s.delete_suffix("_name") }

    own = Array(against).map(&label)
    associated = associated_against.map do |association, attributes|
      "#{association} #{Array(attributes).map { |a| label.call(a).classify }.join("/")}"
    end
    (own + associated).map(&:titleize)
  end
end

ActiveSupport.on_load(:active_record) { extend SearchMethod::Macro }
