# frozen_string_literal: true

require "active_support"
require "active_support/concern"
require_relative "chainable_search/version"

module ChainableSearch
  extend ActiveSupport::Concern

  class_methods do
    def chained_search(search_string)
      return all if search_string.blank?

      search_string.split(";").map(&:strip).reject(&:empty?)
        .inject(all) { |relation, term| relation.search(term) }
    end
  end

  module Macro
    def chainable_search
      include ChainableSearch
    end
  end
end

ActiveSupport.on_load(:active_record) { extend ChainableSearch::Macro }
