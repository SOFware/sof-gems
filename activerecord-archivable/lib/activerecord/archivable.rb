# frozen_string_literal: true

require "active_support"
require "permanent_records"
require_relative "archivable/version"

module Archivable
  extend ActiveSupport::Concern

  included do
    scope :live, -> { where(deleted_at: nil) }
    scope :archived, -> { where.not(deleted_at: nil) }
  end

  module ClassMethods
    def deleted
      unscoped.where.not(deleted_at: nil)
    end

    def dependent_destroy_associations
      reflect_on_all_associations.select do |assoc|
        assoc.options[:dependent] == :destroy
      end
    end
  end

  def archived?
    !!deleted_at
  end
  alias_method :soft_deleted?, :archived?

  def being_soft_deleted?
    deleted_at_changed? && deleted_at.present?
  end

  def newly_archived?
    saved_change_to_deleted_at? && deleted_at.present?
  end

  def exterminate
    self.class.dependent_destroy_associations.each do |assoc|
      Array(send(assoc.name)).each(&:exterminate)
    end
    reload
    destroy(:force)
  end

  def restore
    revive if archived?
    self
  end
end
