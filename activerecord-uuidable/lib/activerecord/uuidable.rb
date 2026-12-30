# frozen_string_literal: true

require "securerandom"
require "active_support"
require "active_support/concern"
require_relative "uuidable/version"

module Uuidable
  extend ActiveSupport::Concern

  MATCHER = /\A\h{8}-\h{4}-4\h{3}-[89ab]\h{3}-\h{12}\z/i

  def self.matcher = MATCHER

  def self.===(value) = MATCHER === value

  module Macro
    def uuidable
      include Uuidable
    end
  end

  included do
    before_validation :_set_uuid
    before_save :_set_uuid

    validates :uuid, presence: true, format: {with: MATCHER, message: "must be a valid UUID format"}
  end

  private

  def _set_uuid
    self.uuid = SecureRandom.uuid if uuid.blank?
  end
end

ActiveSupport.on_load(:active_record) { extend Uuidable::Macro }
